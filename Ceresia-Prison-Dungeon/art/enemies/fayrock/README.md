# Fayrock Crow sprites

Original Ceresia crow, charcoal-indigo feathers, one visible amber eye. Ten unique right-facing frames in equal 96×96 cells, no gutters. See `crow-layout.json` for actual alpha bounds and state/frame order. Mirror horizontally for left while keeping the (48,48) BODY pivot fixed. `back` reuses the circle flight.

In `scripts/crow.gd`, preserve the existing ground shadow, state transition timing, warning line, damage flash/freeze tint and `high` offset. Draw the atlas at 2/3 scale with pivot at `Vector2(0,-high)` after applying horizontal facing. Do not add the height in the art or change collision/damage. `crow-perch.png` is the same first frame as the atlas. No code changes or physical playtest.

Source: Ceresia sprite checklist, Earth Dungeon 2.3 (9d65f684). Original art, no existing protected game sprites reproduced.
