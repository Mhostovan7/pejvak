package com.example.music

import android.Manifest
import android.content.ContentUris
import android.content.pm.PackageManager
import android.database.Cursor
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {

    companion object {
        private const val CHANNEL_NAME = "pejvak/device_music"
        private const val AUDIO_PERMISSION_REQUEST_CODE = 5201
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "requestAudioPermission" -> {
                    requestAudioPermission(result)
                }

                "queryDeviceMusics" -> {
                    queryDeviceMusics(result)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun getAudioPermission(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
    }

    private fun requestAudioPermission(result: MethodChannel.Result) {
        val permission = getAudioPermission()

        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }

        if (pendingPermissionResult != null) {
            result.error(
                "PERMISSION_REQUEST_IN_PROGRESS",
                "Permission request already running.",
                null
            )
            return
        }

        pendingPermissionResult = result

        requestPermissions(
            arrayOf(permission),
            AUDIO_PERMISSION_REQUEST_CODE
        )
    }

    private fun queryDeviceMusics(result: MethodChannel.Result) {

        if (checkSelfPermission(getAudioPermission()) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            result.error(
                "PERMISSION_DENIED",
                "Audio permission is required.",
                null
            )
            return
        }

        Thread {
            try {
                val musics = mutableListOf<Map<String, Any?>>()

                val collection =
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

                // Android 10+: Relative path
                // Older Android versions: Absolute file path
                val folderColumn = if (
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
                ) {
                    MediaStore.MediaColumns.RELATIVE_PATH
                } else {
                    MediaStore.Audio.Media.DATA
                }

                val projection = arrayOf(
                    MediaStore.Audio.Media._ID,
                    MediaStore.Audio.Media.DISPLAY_NAME,
                    MediaStore.Audio.Media.TITLE,
                    MediaStore.Audio.Media.ARTIST,
                    MediaStore.Audio.Media.ALBUM,
                    MediaStore.Audio.Media.DURATION,
                    MediaStore.Audio.Media.DATE_ADDED,
                    MediaStore.Audio.Media.YEAR,
                    folderColumn
                )

                val selection =
                    "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND " +
                    "${MediaStore.Audio.Media.DURATION} > 0"

                val sortOrder =
                    "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

                contentResolver.query(
                    collection,
                    projection,
                    selection,
                    null,
                    sortOrder
                )?.use { cursor ->

                    val idIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media._ID
                    )

                    val nameIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.DISPLAY_NAME
                    )

                    val titleIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.TITLE
                    )

                    val artistIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.ARTIST
                    )

                    val albumIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.ALBUM
                    )

                    val durationIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.DURATION
                    )

                    val dateAddedIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.DATE_ADDED
                    )

                    val yearIndex = cursor.getColumnIndexOrThrow(
                        MediaStore.Audio.Media.YEAR
                    )

                    val folderIndex = cursor.getColumnIndex(folderColumn)

                    while (cursor.moveToNext()) {

                        val id = cursor.getLong(idIndex)

                        val displayName = readText(cursor, nameIndex)

                        val title = readText(cursor, titleIndex)
                            ?: displayName
                                ?.substringBeforeLast(".", displayName)
                            ?: "Unknown track"

                        val artist = readText(cursor, artistIndex)
                            ?: "Unknown artist"

                        val album = readText(cursor, albumIndex)

                        val duration = cursor.getLong(durationIndex)

                        val dateAdded = cursor.getLong(dateAddedIndex)

                        val year = if (cursor.isNull(yearIndex)) {
                            null
                        } else {
                            cursor.getInt(yearIndex).takeIf { it > 0 }
                        }

                        // دریافت مسیر پوشه اصلی آهنگ
                        val rawFolderPath = if (
                            folderIndex >= 0 && !cursor.isNull(folderIndex)
                        ) {
                            cursor.getString(folderIndex)
                        } else {
                            null
                        }

                        val folderPath = getFolderPath(rawFolderPath)

                        // URI اصلی فایل برای پخش مستقیم
                        val contentUri = ContentUris.withAppendedId(
                            collection,
                            id
                        ).toString()

                        musics.add(
                            mapOf(
                                "id" to id,
                                "title" to title,
                                "artist" to artist,
                                "album" to album,
                                "durationMs" to duration,
                                "dateAdded" to dateAdded,
                                "year" to year,
                                "uri" to contentUri,
                                "folderPath" to folderPath
                            )
                        )
                    }
                }

                runOnUiThread {
                    result.success(musics)
                }

            } catch (e: Exception) {
                runOnUiThread {
                    result.error(
                        "MEDIA_STORE_QUERY_FAILED",
                        e.message ?: "Unknown error",
                        null
                    )
                }
            }

        }.start()
    }

    private fun getFolderPath(rawPath: String?): String {

        if (rawPath.isNullOrBlank()) {
            return ""
        }

        // Android 10 and newer:
        // RELATIVE_PATH example: Music/Albums/
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return rawPath.trim().trim('/')
        }

        // Android 9 and older:
        // DATA example: /storage/emulated/0/Music/song.mp3
        val parent = java.io.File(rawPath)
            .parentFile
            ?.absolutePath
            ?: return ""

        val root = Environment
            .getExternalStorageDirectory()
            .absolutePath

        return when {
            parent == root -> ""

            parent.startsWith("$root/") -> {
                parent.removePrefix("$root/").trim('/')
            }

            else -> {
                parent.trim('/')
            }
        }
    }

    private fun readText(cursor: Cursor, index: Int): String? {
        if (cursor.isNull(index)) return null

        return cursor.getString(index)
            ?.trim()
            ?.takeIf {
                it.isNotEmpty() &&
                !it.equals("<unknown>", ignoreCase = true)
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(
            requestCode,
            permissions,
            grantResults
        )

        if (requestCode == AUDIO_PERMISSION_REQUEST_CODE) {

            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED

            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }
}