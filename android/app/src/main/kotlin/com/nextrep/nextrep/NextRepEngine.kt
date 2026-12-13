package com.nextrep.nextrep

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.nextrep.nextrep.widget.WidgetChannel
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Architecture A2 (ANDROID_WIDGET_SPEC § 6.3; Phase 13E1 § 6): **one**
 * Flutter engine doing NextRep's work in the main process, shared by
 * MainActivity and the Quick Hydration widget's commands.
 *
 * * Created once, on the main thread, by whichever needs it first:
 *   MainActivity ([obtainForActivity]) or a widget command's coordinator
 *   job ([ensureFromWorker], which asks the main thread and waits on its
 *   own thread, never holding a render or coordinator lock).
 * * Every plugin is registered once, by the engine's constructor
 *   (`FlutterEngine(context)` registers the generated plugins). Activity
 *   attachment never registers them again (FlutterActivity skips
 *   registration for an engine its host provides).
 * * Dart runs once per engine. MainActivity attaching to an engine that
 *   is already running Dart doesn't restart it (FlutterActivity only
 *   executes the entrypoint when the engine isn't executing Dart yet).
 *   When MainActivity creates the engine it lets FlutterActivity execute
 *   `main` as it always did (initial route from the launch intent, as
 *   before); a widget command executes `main` with [HEADLESS_ARG], which
 *   runs only the headless-safe start (no UI, no migration).
 * * The engine outlives an activity (`shouldDestroyEngineWithHost` is
 *   false), so a command's database connection, provider container and
 *   reminder plugin state are never torn down under it. It is never
 *   destroyed by NextRep; if Flutter destroys it, the widget channel is
 *   disposed (see [WidgetChannel.dispose]) and the cache entry removed.
 *
 * The `:focus_guard` process never uses this object: it runs no Flutter
 * code.
 */
internal object NextRepEngine {
    const val CACHE_ID = "nextrep_engine"

    /** The headless-safe start's entrypoint argument (`lib/main.dart`). */
    const val HEADLESS_ARG = "nextrep-headless"

    private const val ENGINE_CHANNEL = "com.nextrep.nextrep/engine"
    private const val READY = "ready"
    private const val TAG = "NextRepEngine"

    private val main = Handler(Looper.getMainLooper())

    // Main thread only.
    private var engineChannel: MethodChannel? = null
    private var widgetChannel: WidgetChannel? = null

    /** Activities attached and not yet destroyed (a new launch can attach before the old one goes). */
    private var attachedActivities = 0

    /**
     * An activity was destroyed for a configuration change and its
     * successor hasn't attached yet: that attach keeps the UI. Every other
     * attach is a launch (a first activity, one after the last finished,
     * or a new task replacing a live one).
     */
    private var configChangePending = false

    /** Dart has asked for the UI state ([READY]); attachments are pushed from then on. */
    private var dartReady = false

    /** A launch that happened before Dart was ready, answered by [READY]. */
    private var pendingLaunch = false

    @Volatile
    private var created = 0

    @Volatile
    private var trace: (String) -> Unit = {}

    /** How many engines this process created: 1 at most (W20). */
    val engineCount get() = created

    fun exists(): Boolean = FlutterEngineCache.getInstance().contains(CACHE_ID)

    /** MainActivity's engine: the cached one, or a new one whose Dart FlutterActivity runs. */
    fun obtainForActivity(context: Context): FlutterEngine {
        check(Looper.myLooper() == Looper.getMainLooper()) { "engines are created on the main thread" }
        return cached() ?: create(context, headless = false)
    }

    /**
     * From a coordinator job (never the main thread): makes sure the engine
     * exists, creating it headless on the main thread if needed, and waits
     * up to [timeoutMs] for that. Returns the widget channel, or null if
     * the engine couldn't be created in time (the caller then refuses its
     * command before any marker). Holds nothing while it waits.
     */
    fun ensureFromWorker(context: Context, timeoutMs: Long): WidgetChannel? {
        check(Looper.myLooper() != Looper.getMainLooper()) { "never waits on the main thread" }
        val done = CountDownLatch(1)
        var channel: WidgetChannel? = null
        main.post {
            try {
                if (cached() == null) create(context, headless = true)
                channel = widgetChannel
            } catch (e: RuntimeException) {
                trace("engine creation failed: ${e.javaClass.simpleName}")
            } finally {
                done.countDown()
            }
        }
        if (!done.await(timeoutMs, TimeUnit.MILLISECONDS)) {
            trace("engine not created within $timeoutMs ms")
            return null
        }
        return channel
    }

    /** The engine-scoped widget channel, if an engine exists (main thread). */
    fun widgetChannel(): WidgetChannel? = widgetChannel

    private fun cached(): FlutterEngine? = FlutterEngineCache.getInstance().get(CACHE_ID)

    private fun create(context: Context, headless: Boolean): FlutterEngine {
        val app = context.applicationContext
        val debuggable = (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        trace = { if (debuggable) Log.d(TAG, it) }
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(app)
        loader.ensureInitializationComplete(app, null)
        // Registers every generated plugin, once, for the engine's life.
        val engine = FlutterEngine(app)
        created++
        val messenger = engine.dartExecutor.binaryMessenger
        engineChannel = MethodChannel(messenger, ENGINE_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == READY) {
                    // Dart's start asks once whether an activity is attached;
                    // later attachments are pushed (attachUi).
                    dartReady = true
                    result.success(mapOf("attached" to (attachedActivities > 0), "launch" to pendingLaunch))
                    pendingLaunch = false
                } else {
                    result.notImplemented()
                }
            }
        }
        widgetChannel = WidgetChannel(app, messenger)
        engine.addEngineLifecycleListener(
            object : FlutterEngine.EngineLifecycleListener {
                override fun onPreEngineRestart() = trace("engine restart (hot restart)")

                override fun onEngineWillDestroy() {
                    trace("engine destroyed")
                    widgetChannel?.dispose()
                    widgetChannel = null
                    engineChannel = null
                    attachedActivities = 0
                    configChangePending = false
                    dartReady = false
                    pendingLaunch = false
                    FlutterEngineCache.getInstance().remove(CACHE_ID)
                }
            },
        )
        FlutterEngineCache.getInstance().put(CACHE_ID, engine)
        if (headless) {
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "main"),
                listOf(HEADLESS_ARG),
            )
        }
        trace("engine created headless=$headless count=$created")
        return engine
    }

    /**
     * MainActivity attached (its `configureFlutterEngine`). Tells Dart
     * whether this is a launch (Dart starts the UI, or relaunches it from
     * storage as a new engine used to) or the re-creation after a
     * configuration change (Dart keeps its UI).
     */
    fun activityAttached() {
        val launch = !configChangePending
        configChangePending = false
        attachedActivities++
        trace("activity attached launch=$launch dartReady=$dartReady")
        if (dartReady) {
            engineChannel?.invokeMethod("attachUi", mapOf("launch" to launch))
        } else {
            pendingLaunch = pendingLaunch || launch
        }
    }

    /** MainActivity is being destroyed; [changingConfigurations] for a re-creation. */
    fun activityDestroyed(changingConfigurations: Boolean) {
        attachedActivities = maxOf(0, attachedActivities - 1)
        if (changingConfigurations) configChangePending = true
        trace("activity destroyed changingConfigurations=$changingConfigurations")
    }
}
