package com.nextrep.nextrep.widget

import android.content.Context
import android.content.pm.ApplicationInfo
import android.system.Os
import android.system.OsConstants
import android.util.Log
import com.nextrep.nextrep.NextRepEngine
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/**
 * The one [WidgetCommandCoordinator] of the app's main process, created on
 * first use. The engine's widget channel, the action receiver and the
 * coordinator's own jobs use it; the `:focus_guard` process never does (it
 * runs no widget code).
 */
internal object WidgetJobs {
    private const val TAG = "NextRepWidget"

    /**
     * Quick Hydration's in-memory state (the logging instances and the
     * notice), shared by the coordinator and the render path. Never
     * persisted: a new process starts with neither.
     */
    val water = QuickHydrationState()

    @Volatile
    private var instance: WidgetCommandCoordinator? = null

    fun coordinator(context: Context): WidgetCommandCoordinator =
        instance ?: synchronized(this) {
            instance ?: create(context.applicationContext).also { instance = it }
        }

    private fun create(app: Context): WidgetCommandCoordinator {
        // The engine's start creates this: from then on a text-scale change re-renders (F4).
        ConfigurationRerender.install(app)
        val debuggable = (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val executor = Executors.newSingleThreadExecutor { runnable ->
            Thread(runnable, "nextrep-widget-jobs").apply { isDaemon = true }
        }
        return WidgetCommandCoordinator(
            store = AtomicSnapshotStore(WidgetFiles(app.noBackupFilesDir), SystemFileOps(::syncDirectory)),
            render = { reason -> ArcProgressRenderer.renderAll(app, reason) },
            executor = executor,
            // Job names and stages only: never snapshot content. Silent in
            // release builds.
            trace = { if (debuggable) Log.d(TAG, it) },
            env = object : CommandEnvironment {
                // From the job's thread: the shared engine (A2), created
                // headless if there is none. Its widget channel attaches
                // itself to this coordinator.
                override fun ensureEngine(timeoutMs: Long) = NextRepEngine.ensureFromWorker(app, timeoutMs) != null

                override fun isBound(widgetId: Int) = widgetId in QuickHydrationViews.boundIds(app)
            },
            water = water,
        )
    }

    /** `fsync` of a directory, so a rename or a deletion is durable. */
    private fun syncDirectory(dir: File) {
        try {
            val fd = Os.open(dir.path, OsConstants.O_RDONLY, 0)
            try {
                Os.fsync(fd)
            } finally {
                Os.close(fd)
            }
        } catch (e: android.system.ErrnoException) {
            throw IOException("directory sync failed", e)
        }
    }
}
