# Move from Bitcoin Core or Knots to Bitcoin Roots

**Already using Bitcoin Roots?** Use **Update** in the [blockdyor Community App Store](README.md#add-to-umbrelos). Leave your files where they are. This guide is for a change of Bitcoin provider.

[Prepare](#1-prepare-both-apps) · [Check storage](#2-check-the-paths) · [Move data](#3-move-the-chain-directories) · [Verify sync](#4-verify-the-node) · [Reconnect apps](#5-reconnect-one-app-at-a-time) · [Recovery](#if-something-goes-wrong)

A compatible, fully synchronized mainnet node can reuse its local blockchain. Roots may still need to catch up with new blocks or rebuild indexes. If you have enough disk space, the simplest alternative is to let Roots sync into its own directory and skip steps 2 and 3.

> [!IMPORTANT]
> Moving chain data leaves the old app installed without its local blockchain. **Keep the old app stopped.** Back up your wallets, recovery information, configuration and dependent apps first. Follow the [wallet backup instructions](https://github.com/bitcoin/bitcoin/blob/master/doc/managing-wallets.md) for your software. Check that you can restore those backups.

## 1. Prepare both apps

| App | Umbrel ID | UI | P2P | RPC |
| --- | --- | --- | --- | --- |
| Bitcoin Core | `bitcoin` | `2100` | `8333` | `8332` |
| Bitcoin Knots | `bitcoin-knots` | `2105` | `9333` | `9332` |
| Bitcoin Roots | `blockdyor-bitcoin-roots` | `2111` | `8333` | `8332` |

1. Record your current block height, network and app connections. These instructions assume an **unpruned mainnet node** and a **fresh Roots installation**. For other setups, use a separate sync or get help with the specific configuration.
2. Cleanly stop dependent apps, including Lightning, miners, indexers and explorers. Stop the old Bitcoin node and wait for shutdown. Core and Roots need the same host ports.
3. [Add the store](README.md#add-to-umbrelos) and install **Bitcoin Roots**. Let it create its data directory, then stop it from Umbrel before moving any files.
4. Open **Settings → Advanced → Terminal** on Umbrel or connect with `ssh umbrel@umbrel.local`. Run `sudo docker ps --format '{{.Names}}'` and confirm all affected services are stopped. If the check fails, resolve that first.

## 2. Check the paths

Choose the source for your old node. Run the following blocks in **one terminal session**. For Knots, change `OLD=bitcoin` to `OLD=bitcoin-knots`.

```bash
OLD=bitcoin
SRC="/home/umbrel/umbrel/app-data/$OLD/data/bitcoin"
DST=/home/umbrel/umbrel/app-data/blockdyor-bitcoin-roots/data/bitcoin
```

If either app uses external storage, check **App Settings → Storage** for **each** app. Adjust `SRC` and `DST` to point to the respective Bitcoin directories on the mounted drive before continuing.

```bash
printf 'Source      %s\nDestination %s\n' "$SRC" "$DST"
sudo ls -la "$SRC" "$DST"
sudo du -sh "$SRC/blocks" "$SRC/chainstate" "$DST"
sudo df -h "$SRC" "$DST"
```

**Stop here** if either path is missing, the mounts differ, the destination contains a wallet or chain you use, or a command fails. A move between drives may copy hundreds of gigabytes. The procedure below uses same-filesystem renames only.

![Directory map showing blocks, chainstate and indexes moving while configuration stays with its original app](docs/migration-files-map.png)

Move the complete `blocks/` directory, including `xor.dat` when present, together with `chainstate/` and optional `indexes/`. Leave wallet files, `bitcoin.conf`, `umbrel-bitcoin.conf`, `settings.json`, Tor and I2P data with their respective apps.

## 3. Move the chain directories

Check the printed paths once more. This step requires Python 3. It saves any initial Roots chain directories in `roots-before-move` beside the destination Bitcoin directory. It stops on an existing backup or unexpected layout.

> [!WARNING]
> Each directory moves separately. If a move fails, keep both apps stopped and [review the directories](#if-something-goes-wrong) before continuing. Do not rerun the command over a partial move.

```bash
sudo python3 - "${SRC:?Set SRC in step 2}" "${DST:?Set DST in step 2}" <<'PY'
import os
from pathlib import Path
import subprocess
import sys

src, dst = (Path(arg).resolve(strict=True) for arg in sys.argv[1:])
backup = dst.parent / "roots-before-move"
if src.name != "bitcoin" or dst.name != "bitcoin" or src.samefile(dst):
    sys.exit("Check the two Bitcoin data directories.")
if src in dst.parents or dst in src.parents or src.stat().st_dev != dst.stat().st_dev:
    sys.exit("Use separate directories on the same filesystem.")
running = subprocess.check_output(["docker", "ps", "--format", "{{.Names}}"], text=True)
if any(n.startswith(("bitcoin_", "bitcoin-", "blockdyor-bitcoin-roots")) for n in running.splitlines()):
    sys.exit("A Bitcoin service is still running. Check docker ps.")
if (dst / "wallet.dat").exists() or any(dst.glob("*/wallet.dat")) or (dst / "wallets").exists():
    sys.exit("Check existing wallet data in the destination.")
if not (src / "blocks/index").is_dir() or not (src / "chainstate/CURRENT").is_file():
    sys.exit("Source chain data is incomplete.")
names = ("blocks", "chainstate", "indexes")
for root in (src, dst):
    for name in names:
        path = root / name
        if path.is_symlink() or (path.exists() and (not path.is_dir() or os.path.ismount(path))):
            sys.exit(f"Check unexpected path {path}")
        if path.exists() and path.stat().st_uid != 1000:
            sys.exit(f"Check ownership of {path} before moving.")
backup.mkdir(mode=0o700)
for name in names:
    if (dst / name).exists():
        os.rename(dst / name, backup / name)
        print(f"Saved {backup / name}")
    if (src / name).exists():
        os.rename(src / name, dst / name)
        print(f"Moved {src / name} to {dst / name}")
PY
```

Inspect the result before starting Roots. Compare the sizes with step 2 and confirm that the original block files are present.

```bash
sudo ls -la "$DST"
sudo ls -la "$DST/blocks" | head -20
sudo du -sh "$DST/blocks" "$DST/chainstate"
```

## 4. Verify the node

Start **Bitcoin Roots** from Umbrel. Open **Home** and check the block height against the value you recorded. Allow time for verification and catching up.

![Bitcoin Roots dashboard showing peers and synchronization progress](blockdyor-bitcoin-roots/gallery_1.png)

For a closer look, find the app container with `sudo docker ps --format '{{.Names}}'`. Substitute its actual name if different.

```bash
sudo docker logs --tail 60 blockdyor-bitcoin-roots_app_1
sudo docker exec blockdyor-bitcoin-roots_app_1 bitcoin-cli -datadir=/data/bitcoin -rpcport=8332 getblockchaininfo
```

- **Starting up** — RPC code `-28` can appear while the block index loads. Look for `Done loading` and peer connections.
- **Ready** — Confirm `chain` is `main`, `blocks` has caught up with `headers`, `verificationprogress` is near 1 and `initialblockdownload` is false.
- **Unexpected height zero, corruption or reindex request** — Stop Roots and check the data paths and backups. Avoid deleting files or starting a rebuild while diagnosing.
- **Status unavailable** — The browser could not confirm node status. Check the logs and RPC output before making changes to the node.

## 5. Reconnect one app at a time

Open the dependent app’s **Settings → Connections** (called **Dependencies** on some versions). Select **Bitcoin Roots** for Bitcoin, save and start the app. Check its logs and block height before proceeding.

![Umbrel provider picker with Bitcoin Roots available](docs/migration-umbrel-dependencies.png)

| App | Check after switching |
| --- | --- |
| Core Lightning | RPC authentication succeeds and the block height advances. |
| Lightning Node (LND) | RPC connects and ZMQ delivers raw blocks and transactions on `28332` and `28333`. |
| DATUM Gateway | RPC provides fresh templates. Enable **Settings → Interfaces → DATUM Block Notifications** in Roots if you use the local gateway. |
| Bassin | Check RPC and ZMQ block hashes on `28334`. For IPC clients, enable **IPC Mining Interface** under **Settings → Interfaces** and verify socket access. |
| Public Pool | Confirm that block templates refresh. |
| Electrs or Fulcrum | Check the selected node and index height. Review custom host overrides, RPC credentials and Electrs whitebind connectivity on `8335`. |
| Mempool | Verify both its Bitcoin and Electrum providers after the indexer catches up. |

The default internal node address is `10.21.120.8:8332`. Umbrel passes the provider’s [connection settings](blockdyor-bitcoin-roots/exports.sh) to dependent apps. Repeated `401 Unauthorized`, `ECONNREFUSED` or `EHOSTUNREACH` messages warrant checking provider selection and service readiness.

<details>
<summary><strong>Optional checks for policy and incoming peers</strong></summary>

Review **Settings → Relay &amp; Mining** before changing replacement, anchor or template rules. Check the requirements of your Lightning and mining software first.

![Relay and mining settings in Bitcoin Roots](blockdyor-bitcoin-roots/gallery_4.png)

Outbound, Tor and I2P users can skip router changes. To accept inbound clearnet peers, enable incoming clearnet connections in **Settings → Peers** and forward TCP `8333` to port `8333` on your Umbrel. Check any old Knots rule on port `9333`. Never forward [RPC port 8332](https://github.com/bitcoin/bitcoin/blob/master/doc/JSON-RPC-interface.md) to the internet.

![Router example forwarding TCP 8333 to the Umbrel host](docs/migration-router-ports.png)

</details>

## 6. Keep your recovery options open

Leave the old node stopped until every app works and your wallet backups are verified. Check whether any wallet, labels, custom configuration or other data remain in the old app before considering uninstallation. Preserve `data/tor/` in private backups if you want to keep the Roots onion identities.

## If something goes wrong

1. Stop dependent apps and both nodes. Preserve the logs privately. Inspect the source, destination and `roots-before-move` directories. The latter holds only the initial Roots directories.
2. If Roots **has never started with the moved files**, use the printed move log to reverse completed renames in reverse order. Return each moved directory to its original path only if the original path is absent. Restore the initial Roots directories last.
3. If Roots **has opened the data**, check compatibility with your old node version before switching back. Restore a known-good backup or sync separately if unsure. Keep Lightning data and wallet recovery procedures separate from blockchain recovery.
4. For help, [open an issue](https://github.com/blockdyor/blockdyor-umbrel-community-app-store/issues) with the app versions and redacted errors. Remove wallet details, addresses, RPC credentials and onion identities.
