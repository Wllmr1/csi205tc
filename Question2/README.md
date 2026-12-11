# Question 2: GitHub Pages website and network analysis

## Files
| Path | Purpose |
| --- | --- |
| `site/` | The website exactly as deployed: `index.html`, `network.html` (live Navigation Timing waterfall and RTT test), `assets/` |
| `net_analysis.sh` | Runs nslookup/dig, ping, traceroute (UDP, ICMP, TCP 443), curl timing, TLS certificate checks and saves every output |
| `results/<timestamp>/` | Saved outputs of `net_analysis.sh` |
| `captures/` | Wireshark captures (`.pcapng`) and the TLS key log used to decrypt HTTP/2 |
| `screenshots/` | Screenshots used in the report |

## Deploy
1. Create a **public** repository named `Wllmr1.github.io`.
2. Upload the contents of `site/` to the root of its `main` branch.
3. Settings > Pages: Source = Deploy from a branch, Branch = `main` / root.
4. After about a minute the site is live at https://wllmr1.github.io

## Analyse
```bash
bash net_analysis.sh                       # wllmr1.github.io vs www.xjtlu.edu.cn
```
Wireshark: capture on Wi-Fi with filter `host wllmr1.github.io or dns`, then load the page in a
private browser window. To decrypt TLS, start the browser with `SSLKEYLOGFILE` set (see the run guide)
and point Wireshark to that file (Preferences > Protocols > TLS > (Pre)-Master-Secret log filename).
