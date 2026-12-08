package com.nextrep.nextrep.widget

import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/** The filesystem steps of a publication, separable so tests can fail each one. */
internal interface FileOps {
    /** Writes [bytes] to [file], flushes and `fsync`s it. */
    fun writeAndSync(file: File, bytes: ByteArray)

    /** Atomically replaces [to] with [from] (same directory). */
    fun rename(from: File, to: File): Boolean

    fun delete(file: File): Boolean

    /** `fsync` of the directory, so a rename or deletion survives a crash. */
    fun syncDirectory(dir: File)
}

/** The real steps. [directorySync] is Android's `Os.fsync` in the app; JVM tests pass their own. */
internal class SystemFileOps(private val directorySync: (File) -> Unit) : FileOps {
    override fun writeAndSync(file: File, bytes: ByteArray) {
        FileOutputStream(file).use { out ->
            out.write(bytes)
            out.flush()
            out.fd.sync()
        }
    }

    override fun rename(from: File, to: File): Boolean = from.renameTo(to)

    override fun delete(file: File): Boolean = file.delete()

    override fun syncDirectory(dir: File) = directorySync(dir)
}

/** Where a publication or an invalidation stopped. */
internal enum class StoreStage { DIRECTORY, WRITE, RENAME, DIRECTORY_SYNC, DELETE }

internal sealed class StoreResult {
    object Done : StoreResult()

    /** Nothing claimed: [stage] says how far it got. */
    data class Failed(val stage: StoreStage, val error: String) : StoreResult()
}

/**
 * The only writer of `snapshot.json` (M1). Only [WidgetCommandCoordinator]
 * holds one, and calls it from inside its serial jobs.
 *
 * Publication: a temporary file in the same private directory, written and
 * `fsync`ed, renamed over the snapshot, then the directory `fsync`ed.
 * Readers see the old file or the new one, never a partial one. A failure
 * before the rename leaves the old snapshot exactly as it was and removes
 * the temporary file. A failed directory `fsync` comes after the rename:
 * the new snapshot is what readers see, but its durability isn't
 * established, so the publication is reported as failed, never as done.
 *
 * It never touches the command marker.
 */
internal class AtomicSnapshotStore(private val files: WidgetFiles, private val ops: FileOps) {
    private val temporary get() = File(files.dir, TEMPORARY)

    fun publish(bytes: ByteArray): StoreResult {
        if (!files.dir.isDirectory && !files.dir.mkdirs() && !files.dir.isDirectory) {
            return StoreResult.Failed(StoreStage.DIRECTORY, "could not create the widgets directory")
        }
        val tmp = temporary
        try {
            ops.writeAndSync(tmp, bytes)
        } catch (e: IOException) {
            discard(tmp)
            return StoreResult.Failed(StoreStage.WRITE, e.javaClass.simpleName)
        }
        val renamed = try {
            ops.rename(tmp, files.snapshot)
        } catch (e: SecurityException) {
            false
        }
        if (!renamed) {
            discard(tmp)
            return StoreResult.Failed(StoreStage.RENAME, "rename failed")
        }
        return try {
            ops.syncDirectory(files.dir)
            StoreResult.Done
        } catch (e: IOException) {
            StoreResult.Failed(StoreStage.DIRECTORY_SYNC, e.javaClass.simpleName)
        }
    }

    /**
     * Deletes the snapshot (and any temporary file), never the marker.
     * Done only when the file is established to be gone and the
     * directory is synced.
     */
    fun invalidate(): StoreResult {
        discard(temporary)
        val snapshot = files.snapshot
        if (snapshot.exists()) {
            val deleted = try {
                ops.delete(snapshot)
            } catch (e: SecurityException) {
                false
            }
            if (!deleted || snapshot.exists()) return StoreResult.Failed(StoreStage.DELETE, "delete failed")
        }
        if (!files.dir.isDirectory) return StoreResult.Done
        return try {
            ops.syncDirectory(files.dir)
            StoreResult.Done
        } catch (e: IOException) {
            StoreResult.Failed(StoreStage.DIRECTORY_SYNC, e.javaClass.simpleName)
        }
    }

    private fun discard(file: File) {
        try {
            if (file.exists()) file.delete()
        } catch (e: SecurityException) {
            // Best effort: a leftover temporary file is never read.
        }
    }

    companion object {
        const val TEMPORARY = "snapshot.json.tmp"
    }
}
