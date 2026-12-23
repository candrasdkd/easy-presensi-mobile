package id.pengajian.absensi_pengajian

import android.app.Activity
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.provider.OpenableColumns
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Kanal "absensi/berkas": membuka pemilih file bawaan Android (tanpa izin
 * penyimpanan) dan mengembalikan {nama, isi} file yang dipilih.
 */
class MainActivity : FlutterActivity() {
    private var hasilTertunda: MethodChannel.Result? = null
    private val latar = Executors.newSingleThreadExecutor()
    private var suara: SuaraAbsen? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "absensi/layar")
            .setMethodCallHandler { call, result ->
                if (call.method == "nyala") {
                    if (call.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else if (call.method == "versi") {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    result.success("${info.versionName} (${info.longVersionCode})")
                } else {
                    result.notImplemented()
                }
            }
        // Tombol volume mengatur besar nada absen, bukan nada dering.
        volumeControlStream = AudioManager.STREAM_MUSIC
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "absensi/suara")
            .setMethodCallHandler { call, result ->
                val s = suara ?: SuaraAbsen(this).also { suara = it }
                if (call.method == "putar") s.putar(call.arguments as String)
                result.success(null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "absensi/berkas")
            .setMethodCallHandler { call, result ->
                if (call.method == "bagikan") {
                    bagikan(
                        call.argument<String>("nama")!!,
                        call.argument<ByteArray>("isi")!!,
                        call.argument<String>("mime")!!,
                        result,
                    )
                    return@setMethodCallHandler
                }
                if (call.method != "pilih") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (hasilTertunda != null) {
                    result.error("SIBUK", "Pemilih file sedang terbuka", null)
                    return@setMethodCallHandler
                }
                hasilTertunda = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                    putExtra(
                        Intent.EXTRA_MIME_TYPES,
                        arrayOf(
                            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                            "application/vnd.ms-excel",
                            "text/csv",
                            "text/comma-separated-values",
                            "text/plain",
                            "application/octet-stream",
                        ),
                    )
                }
                startActivityForResult(intent, KODE_PILIH)
            }
    }

    override fun onDestroy() {
        suara?.lepas()
        suara = null
        super.onDestroy()
    }

    @Deprecated("Cukup untuk satu pemilih file")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != KODE_PILIH) return
        val result = hasilTertunda ?: return
        hasilTertunda = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        latar.execute {
            try {
                val isi = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    ?: throw IllegalStateException("File tidak bisa dibuka")
                val nama = namaFile(uri)
                runOnUiThread { result.success(mapOf("nama" to nama, "isi" to isi)) }
            } catch (e: Exception) {
                runOnUiThread { result.error("BACA", e.message, null) }
            }
        }
    }

    /** Simpan ke cache lalu buka lembar "Bagikan" Android (WhatsApp, Drive, dll). */
    private fun bagikan(nama: String, isi: ByteArray, mime: String, result: MethodChannel.Result) {
        latar.execute {
            try {
                val folder = File(cacheDir, "ekspor").apply { mkdirs() }
                folder.listFiles()?.forEach { it.delete() }
                val berkas = File(folder, nama).apply { writeBytes(isi) }
                val uri = FileProvider.getUriForFile(this, "$packageName.berkas", berkas)
                val kirim = Intent(Intent.ACTION_SEND).apply {
                    type = mime
                    putExtra(Intent.EXTRA_STREAM, uri)
                    putExtra(Intent.EXTRA_SUBJECT, nama)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                runOnUiThread {
                    startActivity(Intent.createChooser(kirim, nama))
                    result.success(null)
                }
            } catch (e: Exception) {
                runOnUiThread { result.error("BAGIKAN", e.message, null) }
            }
        }
    }

    private fun namaFile(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { c -> if (c.moveToFirst()) return c.getString(0) }
        return uri.lastPathSegment ?: "file"
    }

    companion object {
        private const val KODE_PILIH = 4107
    }
}
