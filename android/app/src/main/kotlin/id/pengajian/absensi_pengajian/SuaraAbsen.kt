package id.pengajian.absensi_pengajian

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool

/**
 * Nada pendek hasil scan. Lewat jalur media, supaya tetap terdengar saat HP
 * di mode senyap dan besarnya diatur dengan tombol volume.
 */
class SuaraAbsen(context: Context) {
    private val kolam = SoundPool.Builder()
        .setMaxStreams(1)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
        )
        .build()
    private val siap = mutableSetOf<Int>()
    private var tertunda: Int? = null
    private val nada: Map<String, Int>

    init {
        kolam.setOnLoadCompleteListener { _, id, status ->
            if (status != 0) return@setOnLoadCompleteListener
            siap += id
            if (tertunda == id) mainkan(id)
        }
        nada = mapOf(
            "berhasil" to kolam.load(context, R.raw.absen_berhasil, 1),
            "sudah" to kolam.load(context, R.raw.absen_sudah, 1),
            "gagal" to kolam.load(context, R.raw.absen_gagal, 1),
        )
    }

    fun putar(nama: String) {
        val id = nada[nama] ?: return
        // Baru dibuka: nadanya masih dimuat, putar begitu siap.
        if (id in siap) mainkan(id) else tertunda = id
    }

    fun lepas() = kolam.release()

    private fun mainkan(id: Int) {
        tertunda = null
        kolam.play(id, 1f, 1f, 1, 0, 1f)
    }
}
