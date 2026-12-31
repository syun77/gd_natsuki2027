"""Versioned fixed-step input sequences. No simulation state is injected."""
import struct

ACTIONS = ("move_left", "move_right", "aim_left", "aim_right", "aim_up", "aim_down", "jump", "gum_action")
# Run, brake underneath (9,16), fire up, build tension, kick, brake on the ledge.
OPENING = [(34, "move_right"), (12, ""), (1, "aim_up gum_action"), (2, "aim_up"),
           (25, ""), (10, "move_right"), (1, "move_right jump"), (53, "move_right"), (24, "")]


# Action ticks are relative to the first controllable physics step after entry.
# The second climb, broken floors, boxes, moving platforms and final swing are
# all traversed with the same movement, jump and gum inputs as the opening.
JUMPS = {
    162, 172, 230, 307, 342, 380, 425, 508, 532, 543, 598, 627, 678, 719,
    778, 808, 884, 911, 961, 1002, 1041, 1100, 1122, 1150, 1158, 1176,
    1198, 1222, 1320, 1344, 1371, 1422, 1443, 1467, 1504, 1528, 1559,
    1586, 1641, 1692, 1747, 1797, 1882, 1912, 1928, 1935,
}
SHOTS = {
    **dict.fromkeys((163, 376, 537, 673, 992, 1189, 1337,
                     1436, 1461, 1495, 1838), "aim_up"),
    1152: "aim_down",
    **dict.fromkeys((1551, 1626, 1741), "aim_up aim_right"),
    1925: "aim_right",
    1932: "aim_right",
}


def clear_route():
    spans = OPENING.copy()
    for tick in range(sum(n for n, _ in OPENING), 2016):
        # Counter-steer under the spike wall to swing back up the last shaft.
        keys = "move_left" if 1843 <= tick < 1882 else "move_right"
        if tick in JUMPS:
            keys += " jump"
        if tick in SHOTS:
            keys += " " + SHOTS[tick] + " gum_action"
        duration, previous = spans[-1]
        if keys == previous:
            spans[-1] = (duration + 1, keys)
        else:
            spans.append((1, keys))
    # The exit animation waits for the audio device to finish the closing sound.
    spans.append((600, ""))
    return spans


ROUTES = {"sprint_opening": OPENING, "sprint_clear": clear_route()}


def input_tape(seed, spans):
    data = bytearray(struct.pack("<4sII", b"NS01", 60, seed))
    for duration, names in spans:
        keys = names.split()
        if not set(keys).issubset(ACTIONS):
            raise ValueError("Unknown input")
        data.extend(struct.pack("<I8f", duration, *(key in keys for key in ACTIONS)))
    return bytes(data)
