# Related Minecraft Quirks

## yHeadRot update delay when sending look packets

`net.minecraft.core.Direction#orderedByNearest` uses `entity.getViewXRot()` and `entity.getViewYRot()` to determine the nearest facing direction.

- `getViewXRot()` reads `xRot` from the player entity directly — updated immediately when `ServerboundMovePlayerPacket.Rot` is received.
- `getViewYRot()` reads `yHeadRot`, which is updated in `LivingEntity#aiStep` → `LivingEntity#tick`. This means `yHeadRot` is NOT updated immediately when the server receives a look packet — it lags by one tick.

### Impact on piston placement

When we send `ServerboundMovePlayerPacket.Rot(yaw, pitch, ...)` to trick the server about the player's look direction, and then immediately call `useItemOn` to place a piston:

1. The server receives the look packet and updates `xRot` (pitch) immediately.
2. The server does NOT update `yHeadRot` until the player entity ticks.
3. `PistonBaseBlock.getStateForPlacement` calls `context.getNearestLookingDirection()` which uses `getViewYRot()` → reads the old `yHeadRot`.
4. Result: the piston is placed with the wrong facing on the server.

### Workaround

`VanillaAllDirectionApproach` sends the look packet and waits for `waitServerTickPlayerEntityTicks` before placing the piston. For local placement prediction, `BlockPlacer` temporarily sets the player's pitch, yaw and head yaw, then restores them.

## Efficiency takes a tick to apply after switching pickaxes

On Minecraft 1.21.1 and later versions supported here, switching to an enchanted pickaxe and mining in the same server tick can miss the Efficiency bonus. In 1.21.1, `Player#getDestroySpeed` reads `Attributes.MINING_EFFICIENCY`. The server applies the new main-hand equipment modifiers when `LivingEntity#tick` runs `detectEquipmentUpdates`. The pickaxe can already be selected while the attribute still reflects the previous item.

### Impact on breaking bedrock

Without the bonus, the piston may take more than one tick to break. That interrupts the sequence of breaking the torch, breaking the piston and placing the replacement piston in one tick.

### Workaround

Keep the enchanted pickaxe in the main hand. `BlockPlacer` swaps the support block, redstone torch and pistons into the offhand and places them from there. This keeps Efficiency active between placements.

If `InventoryManager.switchToItem` needs to select a pickaxe, it waits for `waitServerTickPlayerEntityTicks` (default 2 client ticks) before mining. This gives the server time to tick the player once. An already selected instant-mining tool skips the wait.
