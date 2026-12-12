package com.github.lxyan2333.bedrockminer.client.render

//? if >=26.1 {
import com.github.lxyan2333.bedrockminer.client.breaking.approach.ApproachBase
import com.github.lxyan2333.bedrockminer.client.config.Configs
import net.minecraft.client.Minecraft
import net.minecraft.core.BlockPos
import net.minecraft.core.SectionPos
import net.minecraft.world.level.Level
import java.lang.ref.WeakReference

/** Rebuild from current client data after rapid piston updates, without touching block states. */
internal object GhostBlockFixer {
    private val queue = SectionRefreshQueue()
    private var world: WeakReference<Level>? = null

    fun schedule(level: Level, approach: ApproachBase) {
        if (!Configs.Generic.REMOVE_GHOST_BLOCKS.booleanValue || Minecraft.getInstance().level !== level) return
        if (world?.get() !== level) {
            clear()
            world = WeakReference(level)
        }
        queue.add(approach.targetPos)
        queue.add(approach.pistonPos)
        queue.add(approach.extendPos)
        queue.add(approach.torchPos)
        approach.supportBlockPos?.let(queue::add)
    }

    fun clear() {
        queue.clear()
        world = null
    }

    fun onTick() = queue.onTick()

    fun onWorldFrame() {
        if (queue.isEmpty()) return
        val mc = Minecraft.getInstance()
        val level = mc.level
        if (level == null || world?.get() !== level || !Configs.Generic.REMOVE_GHOST_BLOCKS.booleanValue) {
            clear()
            return
        }

        //? if >=26.2 {
        val renderer = mc.levelExtractor
        //?} else
        //val renderer = mc.levelRenderer
        queue.onFrame { section ->
            if (level.isLoaded(section.origin())) {
                renderer.setSectionDirty(section.x(), section.y(), section.z())
            }
        }
    }
}

internal class SectionRefreshQueue {
    private class Refresh(val firstTick: Long, val firstFrame: Long) {
        var lastTick = firstTick
        var lastFrame = firstFrame
        var firstDone = false
    }

    private val pending = mutableMapOf<SectionPos, Refresh>()
    private var tick = 0L
    private var frame = 0L

    fun isEmpty() = pending.isEmpty()

    fun clear() = pending.clear()

    fun add(pos: BlockPos) {
        // Match vanilla's one-block padding, including faces across section boundaries.
        for (x in sectionRange(pos.x)) for (y in sectionRange(pos.y)) for (z in sectionRange(pos.z)) {
            val section = SectionPos.of(x, y, z)
            val update = pending[section]
            if (update == null || update.firstDone) {
                pending[section] = Refresh(tick, frame)
            } else {
                update.lastTick = tick
                update.lastFrame = frame
            }
        }
    }

    private fun sectionRange(coord: Int) =
        SectionPos.blockToSectionCoord(coord - 1)..SectionPos.blockToSectionCoord(coord + 1)

    fun onTick() {
        tick++
    }

    fun onFrame(refresh: (SectionPos) -> Unit) {
        frame++
        // Multiple ticks may precede one frame. Allow old uploads to drain, then retry
        // once after the last operation in case an older mesh replaced the first rebuild.
        val entries = pending.iterator()
        while (entries.hasNext()) {
            val (section, update) = entries.next()
            if (!update.firstDone && frame - update.firstFrame >= 3 && tick - update.firstTick >= 2) {
                update.firstDone = true
                refresh(section)
            } else if (frame - update.lastFrame >= 8 && tick - update.lastTick >= 6) {
                entries.remove()
                refresh(section)
            }
        }
    }
}
//?}
