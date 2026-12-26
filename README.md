<p align="center">
  <a href="https://blockdyor.com">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
      <img src="assets/logo-light.svg" width="120" height="120" alt="blockdyor">
    </picture>
  </a>
</p>

<h1 align="center">blockdyor Community App Store</h1>

<p align="center">
  Run a Bitcoin node and a solo mining pool on umbrelOS.
</p>

<p align="center">
  <a href="https://github.com/blockdyor/blockdyor-umbrel-community-app-store/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/blockdyor/blockdyor-umbrel-community-app-store/ci.yml?branch=master&style=flat-square&label=Store%20CI" alt="Store CI"></a>
  <a href="https://sonarcloud.io/summary/overall?id=blockdyor_blockdyor-umbrel-community-app-store"><img src="https://sonarcloud.io/api/project_badges/measure?project=blockdyor_blockdyor-umbrel-community-app-store&metric=alert_status" alt="SonarCloud quality gate"></a>
  <img src="https://img.shields.io/badge/arch-amd64%20%7C%20arm64-111111?style=flat-square" alt="amd64 and arm64">
  <a href="https://blockdyor.com"><img src="https://img.shields.io/badge/web-blockdyor.com-F7931A?style=flat-square" alt="blockdyor.com"></a>
</p>

<p align="center">
  <a href="#add-to-umbrelos">Install</a> ·
  <a href="#bitcoin-roots">Bitcoin Roots</a> ·
  <a href="#bassin">Bassin</a> ·
  <a href="MIGRATION.md">Migration</a> ·
  <a href="#ports--network">Ports</a> ·
  <a href="#faq">FAQ</a>
</p>

## Apps

| App | What it does | Store version | Web UI |
| --- | --- | --- | --- |
| [**Bitcoin Roots**](#bitcoin-roots) | Validate blocks, follow a watch-only wallet and serve other apps. | `32.1.0-roots.4-blockdyor.19` | `2111` |
| [**Bassin**](#bassin) | Point miners at your own CKPool solo mining pool. | `2.2.1` | `5009` |

## Add to umbrelOS

Open **App Store → ⋮ → Community App Stores** on your Umbrel. Paste this URL and select **Add**.

```text
https://github.com/blockdyor/blockdyor-umbrel-community-app-store
```

- **New installation** — Choose an app from the blockdyor store. If you want both, install Bitcoin Roots first and let it synchronize.
- **Existing installation** — Open the app listing in the same store and choose **Update**. Keep the existing app and its data in place.
- **Coming from Core or Knots** — Read the [migration guide](MIGRATION.md) before installing. Core and Roots share ports, so stop Core first.

## Bitcoin Roots

<img src="blockdyor-bitcoin-roots/icon.svg" align="right" width="72" alt="Bitcoin Roots">

`blockdyor-bitcoin-roots` · [User guide](https://github.com/blockdyor/umbrel-bitcoin-roots#watch-only-wallet) · [Releases](https://github.com/blockdyor/umbrel-bitcoin-roots/releases) · [Report an issue](https://github.com/blockdyor/umbrel-bitcoin-roots/issues)

Bitcoin Roots runs a full node with persistent Tor and I2P services. **Home** shows peers, recent blocks and synchronization progress. **Connect** provides the addresses for your own node.

**Wallet** uses the same dark cards as Insights. UTXO and transaction counts sit below your confirmed balance. Pending funds appear on a separate line, and each transaction opens to show its details.

If Home shows **Status unavailable**, the dashboard will retry automatically. **Not running** means the backend confirmed the node stopped.

<p align="center">
  <img src="blockdyor-bitcoin-roots/gallery_2.png" width="820" alt="Watch-only wallet with a confirmed balance, pending funds and recent payments shown using sample data">
</p>

### Connect apps to your node

Choose **Bitcoin Roots** in the other app’s **Connections** or **Dependencies** settings. Umbrel supplies the Bitcoin connection details through [exports.sh](blockdyor-bitcoin-roots/exports.sh).

| You want to use | What to do |
| --- | --- |
| Core Lightning or LND | Select Roots as the Bitcoin provider. Compare the Lightning app’s block height with Home. |
| DATUM Gateway | Select Roots for RPC. To notify DATUM immediately when blocks arrive, enable **DATUM Block Notifications** in **Settings → Interfaces**. |
| Bassin | Use RPC and ZMQ for standard mining. Enable **IPC Mining Interface** under **Settings → Interfaces** for clients that require IPC. |
| Wallets (Sparrow, Blockstream) | On an unpruned node, enable **Built-in Electrum Server** under **Settings → Interfaces**. Wait for indexing, then connect to `umbrel.local:50003` (or your Tailscale IP with `:50003`, SSL off) or the Tor `.onion:50001` address in **Connect → Electrum**. See the [wallet setup guide](https://github.com/blockdyor/umbrel-bitcoin-roots#wallets). |
| P2P exchanges (Bisq, Peach) | For **Bisq** (decentralized, non-KYC), enable **Peer Bloom Filters** under **Settings → Peers**, disable Tor for the Bitcoin network, and set `umbrel.local:8333`. For **Peach** (centralized, non-KYC), use `umbrel.local:50003` (or Tailscale IP `:50003`) with SSL off. See the [P2P exchange setup guide](https://github.com/blockdyor/umbrel-bitcoin-roots#p2p-exchanges). |

<details>
<summary><strong>Node settings, storage and package files</strong></summary>

- **Settings → Relay &amp; Mining** covers data carriers, replacement policy, script limits, dust and block templates. See the [settings reference](https://github.com/blockdyor/umbrel-bitcoin-roots/blob/master/libs/settings/settings.meta.ts) for defaults.
- Umbrel can relocate the app’s `data` directory. The manifest excludes `blocks`, `chainstate` and `indexes` from backups. Keep private backups of wallet records, configuration and `data/tor/` for persistent onion identities.
- [Manifest](blockdyor-bitcoin-roots/umbrel-app.yml) · [Compose](blockdyor-bitcoin-roots/docker-compose.yml) · [Image source](https://github.com/blockdyor/umbrel-bitcoin-roots) · [Upstream app](https://github.com/LuganoPlanB/umbrel-bitcoin-roots) · [Bitcoin Roots node](https://github.com/LuganoPlanB/bitcoin-roots)

</details>

## Bassin

<img src="blockdyor-bassin/icon.svg" align="right" width="72" alt="Bassin">

`blockdyor-bassin` · [Setup guide](https://github.com/blockdyor/bassin/blob/main/docs/getting-started.md) · [FAQ](https://github.com/blockdyor/bassin/blob/main/docs/FAQ.md) · [Report an issue](https://github.com/blockdyor/bassin/issues)

Bassin runs a solo mining pool with no pool fee. Shares measure your miners’ work. They do not generate regular payouts.

### Install & connect a miner

1. Keep a synchronized Bitcoin node running on Umbrel. Choose Bitcoin Roots, Bitcoin Core or Bitcoin Knots as the provider.
2. Install **Bassin** and open **Connect → Worker Setup**. Use **Stratum** for V1 or **Stratum V2** for compatible miners.
3. Enter the pool URL and your own receiving address in the miner settings. Check the worker on the Bassin dashboard.

| Setting | Stratum V1 (default) | Stratum V2 (opt-in) |
| --- | --- | --- |
| Pool URL | `stratum+tcp://<umbrel-address>:3456` | `stratum2+tcp://<umbrel-address>:3457/<authority-pubkey>` |
| Username or identity | `<bitcoin-address>.<worker-name>` | `<bitcoin-address>.<worker-name>` |
| Password | `x` | Unused |

Enable Noise-encrypted V2 in **Settings → Stratum V2**. Copy the authority public key or scan the QR code in **Connect → Stratum V2**. V1 stays active. Optional Job Declaration uses port `3458` and requires IPC.

<details>
<summary><strong>Updates, backups and switching stores</strong></summary>

The [official Umbrel listing](https://apps.umbrel.com/app/bassin) installs `bassin` on port `5008` with its own data. Both packages use the same Stratum ports. Stop the old pool before starting the new one.

Before switching or uninstalling, stop the app and back up the following files privately, outside the web-served `data/www/` directory.

| Path | Contents |
| --- | --- |
| `data/config/ckpool.conf` | Pool configuration, preserved across updates |
| `data/sv2/` | Private Stratum V2 Noise keys |
| `data/www/pool/` and `data/www/users/` | Pool and worker statistics |

See [interrupted first setup](https://github.com/blockdyor/bassin/blob/main/docs/getting-started.md#interrupted-first-setup) for a partial configuration file. Use the [private security reporting process](https://github.com/blockdyor/bassin/blob/main/SECURITY.md) for sensitive issues.

[Manifest](blockdyor-bassin/umbrel-app.yml) · [Compose](blockdyor-bassin/docker-compose.yml) · [Source](https://github.com/blockdyor/bassin)

</details>

## Ports & Network

| App | Host ports | Umbrel network |
| --- | --- | --- |
| Bitcoin Roots | `2111` UI · `8333` P2P · `8332` RPC · `50003` Electrum | Node `10.21.120.8` · Tor `10.21.120.9` · I2P `10.21.120.10` |
| Bassin | `5009` UI · `3456` V1 · `3457` V2 · `3458` Job Declaration | Dynamic addresses |

Keep [RPC](https://github.com/bitcoin/bitcoin/blob/master/doc/JSON-RPC-interface.md) private. Only forward TCP `8333` if you want inbound Bitcoin peers over clearnet.

## FAQ

**Can I keep my old node installed?**

Yes. Bitcoin Core must be stopped while Roots runs. Knots uses `9333` and `9332`. Keep each node’s data separate and follow the [migration guide](MIGRATION.md) to switch providers.

**Do I need to move my blockchain for a Bitcoin Roots update?**

Existing Bitcoin Roots users can update in place. The migration guide is for people switching from a different Bitcoin app.

**Which images run on my device?**

The Compose files pin images by SHA-256 digest. The [integration tests](.github/workflows/ci.yml) and [AMD64 and ARM64 stress tests](.github/workflows/pi5-stress-test.yml) exercise the packages on GitHub Actions.

**How can I check packaging locally?**

Run these from the repository root with the tools listed in [CI](.github/workflows/ci.yml).

```sh
python3 tests/bassin-packaging.py
python3 tests/bitcoin-roots-packaging.py
```

<details>
<summary>Star History</summary>

<a href="https://www.star-history.com/blockdyor/blockdyor-umbrel-community-app-store#history">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=blockdyor/blockdyor-umbrel-community-app-store&type=Date&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=blockdyor/blockdyor-umbrel-community-app-store&type=Date" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=blockdyor/blockdyor-umbrel-community-app-store&type=Date" />
 </picture>
</a>

</details>
