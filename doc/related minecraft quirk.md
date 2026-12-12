# Related Minecraft Quirks

## yHeadRot update delay when sending look packets

`net.minecraft.core.Direction#orderedByNearest` uses `entity.getViewXRot()` and `entity.getViewYRot()` to determine the nearest facing direction.

- `getViewXRot()` reads `xRot` from the player entity directly — updated immediately when `ServerboundMovePlayerPacket.Rot` is received.
- `getViewYRot()` reads `yHeadRot`. On the server, `Player#aiStep` copies the player's yaw into `yHeadRot` when the player ticks, not when the look packet arrives.

### Impact on piston placement

When we send `ServerboundMovePlayerPacket.Rot(yaw, pitch, ...)` to trick the server about the player's look direction, and then immediately call `useItemOn` to place a piston:

1. The server receives the look packet and updates `xRot` (pitch) immediately.
2. The server does NOT update `yHeadRot` until the player entity ticks.
3. `PistonBaseBlock.getStateForPlacement` calls `context.getNearestLookingDirection()` which uses `getViewYRot()` → reads the old `yHeadRot`.
4. Result: the piston is placed with the wrong facing on the server.

On Minecraft 1.19+, the client can receive the correct facing but defer applying it until the server acknowledges the placement. If the extension event arrives first, the client extends the piston in the predicted direction. Correcting the base can then leave a ghost piston head at a position where the server has air. This is a client block state mismatch, so refreshing the render section alone cannot fix it.

### Workaround

`VanillaAllDirectionApproach` sends the look packet and waits for `waitServerTickPlayerEntityTicks` (default: 2 client ticks) before placing the piston. The scheduler runs at `START_CLIENT_TICK`, before attack input. Counting at the end of the level tick would count the click's own tick as the first wait.

For local placement prediction, `BlockPlacer` temporarily sets the player's pitch, yaw and head yaw, then restores them.

Two client ticks do not guarantee that the server has ticked the player. If placement often fails or leaves ghost piston heads, try increasing the wait. This slows down mining.

## Efficiency takes a tick to apply after switching pickaxes

On Minecraft 1.21.1 and later versions supported here, switching to an enchanted pickaxe and mining in the same server tick can miss the Efficiency bonus. In 1.21.1, `Player#getDestroySpeed` reads `Attributes.MINING_EFFICIENCY`. The server applies the new main-hand equipment modifiers when `LivingEntity#tick` runs `detectEquipmentUpdates`. The pickaxe can already be selected while the attribute still reflects the previous item.

### Impact on breaking bedrock

Without the bonus, the piston may take more than one tick to break. That interrupts the sequence of breaking the torch, breaking the piston and placing the replacement piston in one tick.

### Workaround

Keep the enchanted pickaxe in the main hand. `BlockPlacer` swaps the support block, redstone torch and pistons into the offhand and places them from there. This keeps Efficiency active between placements.

If `InventoryManager.switchToItem` needs to select a pickaxe, it waits for `waitServerTickPlayerEntityTicks` (default 2 client ticks) before mining. This gives the server time to tick the player once. An already selected instant-mining tool skips the wait.
