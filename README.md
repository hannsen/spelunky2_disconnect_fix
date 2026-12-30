# Spelunky 2 disconnect fix

In 4-player online games, Spelunky 2 can drop you for good after a connection
loss of only about 2 seconds, even though your internet comes back. This
two-byte patch lets the game recover from short outages.

Unofficial; not affiliated with Mossmouth or BlitWorks.

## Install

You need Windows and your own Steam copy of Spelunky 2 **v1.28 (build 9931159)**.

1. Download the zip from [Releases](../../releases) and extract it.
2. Run `patch.bat`. It finds the game, makes a separate copy (about 600 MB) in
   `Spelunky2-patched` and patches that copy. Your Steam install is not changed.
3. Keep Steam running and start `Spelunky2-patched\Spel2.exe`.

If the game isn't found: `patch.bat -GameDir "X:\path\to\Spelunky 2"`

To uninstall, delete the `Spelunky2-patched` folder. It has its own save file,
so back that up first if you want to keep your progress.

## Results

Tested in 4-player games by blocking the game's network traffic on one PC:

| Outage | Original | Patched |
|---|---|---|
| 2 s | Disconnected | Recovers in about 0.5 s |
| 5 s | Not tested | Recovers in about 0.5 s |
| 10 s | Not tested | Disconnected by the server after about 9 s |

This is based on a small number of tests.

## Limits

- It only protects the player who uses it.
- It can't help with outages longer than about 9 seconds, which is a server limit.
- An outage where your public IP address changes has not been tested.
- After a game update, the patcher refuses to run until it is updated.
- You use a modified game online at your own risk.

## Technical details

After an outage, the server sends the missed inputs in one UDP packet: a 4-byte
header, plus a 4-byte header and up to 124 bytes of input (62 ticks) per player.

    4 + 4 * (4 + 124) = 516 bytes

The client calls `recvfrom` with a length of 512, so it never accepts that
packet. The server keeps resending it and the client can never catch up. With
three players the maximum is 388 bytes, so only 4-player games are affected.

The patch limits the client's own input block to 120 bytes per packet. Any
remaining inputs go out in the next packet. The server then has at most 120
bytes of that player's input to send back:

    4 + 3 * (4 + 124) + (4 + 120) = 512 bytes

| RVA | Original | Patched |
|---|---|---|
| `0x22B905CB` | `cmp edi, 0x7C` | `cmp edi, 0x78` |
| `0x22B905CE` | `mov ebx, 0x7C` | `mov ebx, 0x78` |

A server-side limit of 512 bytes per packet should fix this for everyone
without a game update.
