package com.apps.winka.brainvolve

import android.content.res.AssetManager
import android.media.AudioAttributes
import android.media.SoundPool

internal class FeedbackSounds(assets: AssetManager, assetPath: (String) -> String) {
    private val soundPool = SoundPool.Builder()
        .setMaxStreams(1)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
        )
        .build()
    private val ready = mutableSetOf<Int>()
    private val skills = listOf(
        "memory", "logic", "attention", "math", "spatial", "speed",
        "language", "problem_solving", "patterns", "multitasking",
    ).map { "skill_$it" }
    private val clips = mutableMapOf<String, Int>()
    private var stream = 0

    init {
        soundPool.setOnLoadCompleteListener { _, clip, status ->
            if (status == 0) ready.add(clip)
        }
        val voices = listOf("soft", "bell", "reed")
        val memory = voices.flatMap { voice -> (1..5).map { "memory_${voice}_$it" } }
        for (name in listOf("correct", "review", "complete", "miss", "drum_hit", "drum_click") + skills + memory) {
            try {
                assets.openFd(assetPath("assets/audio/$name.wav")).use {
                    clips[name] = soundPool.load(it, 1)
                }
            } catch (_: java.io.IOException) {
                // Visual feedback remains available if an audio asset cannot load.
            }
        }
    }

    fun play(name: String, rate: Float = 1.0f): Boolean {
        val clip = clips[name] ?: return false
        if (clip !in ready) return false
        stop()
        stream = soundPool.play(clip, 0.8f, 0.8f, 1, 0, rate.coerceIn(0.5f, 2.0f))
        return stream != 0
    }

    fun stop() {
        if (stream != 0) {
            soundPool.stop(stream)
            stream = 0
        }
    }

    fun close() {
        soundPool.setOnLoadCompleteListener(null)
        soundPool.release()
    }
}
