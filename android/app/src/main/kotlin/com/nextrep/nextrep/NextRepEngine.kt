package com.nextrep.nextrep

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Looper
import android.util.Log
import com.nextrep.nextrep.widget.WidgetChannel
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

/**
 * Architecture A2 (ANDROID_WIDGET_SPEC § 6.3; Phase 13E1 § 6): **one**
 * Flutter engine doing NextRep's work in the main process, used by every
 * MainActivity of the process.
 *
 * * Created once, on the main thread, by the first MainActivity
 *   ([obtainForActivity]). Nothing else creates it: no widget, receiver,
 *   job or worker starts Flutter (Phase 13I-B removed the headless start
 *   the interactive widget used).
 * * Every plugin is registered once, by the engine's constructor
 *   (`FlutterEngine(context)` registers the generated plugins). Activity
 *   attachment never registers them again (FlutterActivity skips
 *   registration for an engine its host provides).
 * * Dart runs once per engine: FlutterActivity executes `main` when the
 *   engine isn't executing Dart yet, and only attaches otherwise.
 * * The engine outlives an activity (`shouldDestroyEngineWithHost` is
 *   false), so the database connection, provider container and reminder
 *   plugin state are never torn down under a publication. It is never
 *   destroyed by NextRep; if Flutter destroys it, the widget channel is
 *   disposed (see [WidgetChannel.dispose]) and the cache entry removed.
 *
 * The `:focus_guard` process never uses this object: it runs no Flutter
 * code.
 */
internal object NextRepEngine {
    const val CACHE_ID = "nextrep_engine"

    private const val ENGINE_CHANNEL = "com.nextrep.nextrep/engine"
    private const val READY = "ready"
    private const val TAKE_OPEN_WATER = "takeOpenWater"
    private const val OPEN_WATER = "openWater"
    private const val TAG = "NextRepEngine"

    // Main thread only.
    private var engineChannel: MethodChannel? = null
    private var widgetChannel: WidgetChannel? = null

    /** The widget's "Open Water", until Dart takes it. */
    private val openWater = OpenWater()

    /**
     * An activity was destroyed for a configuration change and its
     * successor hasn't attached yet: that attach keeps the UI. Every other
     * attach is a launch (a first activity, one after the last finished,
     * or a new task replacing a live one).
     */
    private var configChangePending = false

    /** Dart's start is done ([READY]); attachments and taps are pushed from then on. */
    private var dartReady = false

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
        return cached() ?: create(context)
    }

    private fun cached(): FlutterEngine? = FlutterEngineCache.getInstance().get(CACHE_ID)

    private fun create(context: Context): FlutterEngine {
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
                when (call.method) {
                    READY -> {
                        // Later attachments are pushed (attachUi). One
                        // before this needs nothing: Dart's start runs the
                        // UI, for whichever activity is attached.
                        dartReady = true
                        result.success(null)
                    }
                    // Dart asks at each start, launch and tap; true once
                    // per request.
                    TAKE_OPEN_WATER -> result.success(openWater.take())
                    else -> result.notImplemented()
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
                    configChangePending = false
                    dartReady = false
                    FlutterEngineCache.getInstance().remove(CACHE_ID)
                }
            },
        )
        FlutterEngineCache.getInstance().put(CACHE_ID, engine)
        trace("engine created count=$created")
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
        trace("activity attached launch=$launch dartReady=$dartReady")
        if (dartReady) {
            engineChannel?.invokeMethod("attachUi", mapOf("launch" to launch))
        }
    }

    /**
     * "Open Water" opened a new activity: held until Dart takes it, which
     * the launch this activity's attachment starts does. No hint: the
     * previous UI, about to be replaced, must not take it.
     */
    fun openWaterLaunched() {
        openWater.request()
        trace("open water launch")
    }

    /**
     * "Open Water" reached the running activity: held until Dart takes it,
     * and Dart is told. The message is only a hint: one that arrives
     * before the UI listens loses nothing (Dart asks when it does).
     */
    fun openWaterTapped() {
        openWater.request()
        trace("open water tap dartReady=$dartReady")
        if (dartReady) engineChannel?.invokeMethod(OPEN_WATER, null)
    }

    /** MainActivity is being destroyed; [changingConfigurations] for a re-creation. */
    fun activityDestroyed(changingConfigurations: Boolean) {
        if (changingConfigurations) configChangePending = true
        trace("activity destroyed changingConfigurations=$changingConfigurations")
    }
}
