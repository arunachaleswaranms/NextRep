package com.nextrep.nextrep.widget

import android.content.ComponentCallbacks
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Phase 13E3 review, F4: Android tells no widget provider that the text
 * scale changed, so a launcher re-inflates the last views at the new
 * scale. While a NextRep process is alive it hears the change itself
 * ([ComponentCallbacks.onConfigurationChanged] on the application) and
 * re-renders every instance from the snapshot, through the process's one
 * [SerialRenderer].
 *
 * Render only: no engine is started, nothing is written (snapshot, marker,
 * tracking), no job is queued on the coordinator, and nothing polls. A
 * process that isn't running doesn't hear it: the next render (any
 * publish, the midnight alarm, a time change, a launcher update, a resize)
 * fits the new scale. Quick Hydration's text is sized in dp at render
 * ([QuickHydrationViews]), so meanwhile it keeps the measured fit instead
 * of clipping.
 *
 * Installed once per process, by whichever render path starts first.
 */
internal object ConfigurationRerender {
    private val installed = AtomicBoolean(false)
    private val queued = AtomicBoolean(false)

    // Never the main thread: a render waits for the renderer's lock.
    private val worker by lazy {
        Executors.newSingleThreadExecutor { r -> Thread(r, "nextrep-widget-config").apply { isDaemon = true } }
    }

    /** What a render depends on that a configuration change can alter. */
    internal data class Key(val fontScale: Float, val densityDpi: Int, val fontWeightAdjustment: Int) {
        companion object {
            fun of(c: Configuration) = Key(
                c.fontScale,
                c.densityDpi,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) c.fontWeightAdjustment else 0,
            )
        }
    }

    fun install(context: Context) {
        val app = context.applicationContext
        if (!installed.compareAndSet(false, true)) return
        var last = Key.of(app.resources.configuration)
        app.registerComponentCallbacks(
            object : ComponentCallbacks {
                override fun onConfigurationChanged(newConfig: Configuration) {
                    val key = Key.of(newConfig)
                    if (key == last) return
                    last = key
                    // Coalesced: one render covers every change before it starts.
                    if (queued.compareAndSet(false, true)) {
                        worker.execute {
                            queued.set(false)
                            ArcProgressRenderer.renderAll(app, "configuration")
                        }
                    }
                }

                override fun onLowMemory() = Unit
            },
        )
    }
}
