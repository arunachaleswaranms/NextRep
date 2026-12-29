package com.nextrep.nextrep.widget

import java.io.File
import java.io.IOException

/**
 * Where the widget's files live: `noBackupFilesDir/widgets/`
 * (ANDROID_WIDGET_SPEC § 5.3). App-private, not in Auto Backup or device
 * transfer, removed with the app's data. Never external storage, never
 * SharedPreferences, never a database.
 */
internal class WidgetFiles(noBackupDir: File) {
    val dir = File(noBackupDir, DIRECTORY)
    val snapshot = File(dir, SNAPSHOT)

    /**
     * The interactive widget's command marker. Only its development builds
     * wrote one; this build never does, and still honours one that an
     * upgrade left behind (Phase 13I-B).
     */
    val marker = File(dir, MARKER)

    companion object {
        const val DIRECTORY = "widgets"
        const val SNAPSHOT = "snapshot.json"
        const val MARKER = "command.json"
    }
}

/** Whether a command marker exists (spec § 5.5, M6, M7). */
internal enum class MarkerState {
    ABSENT,

    /** A marker exists, whatever its date or content. */
    PRESENT,

    /**
     * Its presence couldn't be established. Treated exactly like [PRESENT]:
     * an unreadable state is never proof that no command is outstanding.
     */
    UNKNOWN,
    ;

    val makesTodayUncertain get() = this != ABSENT
}

/**
 * Read-only access for renderers (providers, the midnight alarm, time
 * changes). It has no method that writes, renames or deletes anything
 * (M1, M6); only [AtomicSnapshotStore], owned by the coordinator, does.
 */
internal class WidgetFileReader(private val files: WidgetFiles) {
    /** The snapshot's bytes, or null if there is none. A file above the size cap is read only up to cap + 1 bytes. */
    fun snapshotBytes(): ByteArray? {
        val file = files.snapshot
        return try {
            if (!file.isFile) return null
            file.inputStream().use { input ->
                val limit = ArcSnapshot.MAX_BYTES + 1
                val buffer = ByteArray(limit)
                var read = 0
                while (read < limit) {
                    val n = input.read(buffer, read, limit - read)
                    if (n < 0) break
                    read += n
                }
                buffer.copyOf(read)
            }
        } catch (e: IOException) {
            // Unreadable is unavailable, never an old value.
            ByteArray(ArcSnapshot.MAX_BYTES + 1)
        } catch (e: SecurityException) {
            ByteArray(ArcSnapshot.MAX_BYTES + 1)
        }
    }

    fun read(): SnapshotRead = ArcSnapshotParser.parse(snapshotBytes())

    /**
     * Any marker, whatever its date and even if it can't be parsed, makes
     * today's count uncertain. Its content is never read to decide
     * anything (spec § 5.3: display-only).
     */
    fun marker(): MarkerState = try {
        when {
            files.marker.exists() -> MarkerState.PRESENT
            // exists() is false on an I/O error too: only a listable
            // directory without the file proves there is none.
            !files.dir.exists() -> MarkerState.ABSENT
            files.dir.list()?.contains(WidgetFiles.MARKER) == false -> MarkerState.ABSENT
            else -> MarkerState.UNKNOWN
        }
    } catch (e: SecurityException) {
        MarkerState.UNKNOWN
    }
}
