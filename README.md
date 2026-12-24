# docker-camoucat

[camofox-browser](https://github.com/jo-inc/camofox-browser), a browser driven over HTTP, with five changes from its own image:

- **The latest browser.** [Camoucat](https://github.com/daijro/camoucat), the new name of Camoufox, betas included.
- **Paste works in its screen.** The VNC server of the original does not hand the clipboard over to the browser.
- **Its screen is the window.** The original shows a fixed display, which cuts large windows and leaves black around small ones.
- **Its screen comes back.** In the original, it stays dead once the browser has stopped, which it does after a few minutes without a tab.
- **Its health probe stays out of the way.** The original opens a window over yours after two minutes without a page load, with a session of its own.

```bash
docker run -d --name camoucat --shm-size 1g -p 127.0.0.1:9377:9377 -p 127.0.0.1:6080:6080 -e ENABLE_VNC=1 -e VNC_BIND=0.0.0.0 -v camoucat:/root/.camofox ghcr.io/aslafy-z/docker-camoucat
```

Open a page:

```bash
curl -H 'Content-Type: application/json' http://localhost:9377/tabs -d '{"userId":"me","sessionKey":"me","url":"https://example.com"}'
```

Its screen is on <http://localhost:6080/vnc.html>. To paste, open the tab on the left, put the text under the clipboard icon, then press Ctrl+V in the page. Copying from the page to your machine does not work.

> [!WARNING]
> Whoever reaches these two ports controls the browser and its sessions. Keep them on `127.0.0.1`, or set `CAMOFOX_ACCESS_KEY` and `VNC_PASSWORD`.

The API and the other settings are those of [camofox-browser](https://github.com/jo-inc/camofox-browser#environment-variables). Its crash reports are on by default: `CAMOFOX_CRASH_REPORT_ENABLED=false` turns them off.

## Tags

| Tag | Holds |
| --- | --- |
| `latest` | The last build |
| `159.0-beta.52` | A version of Camoucat. The commit it was built from is tagged `v159.0-beta.52` |

A tag moves when the same version is built again, after an update of camofox-browser or of this repository: pin the digest to stay on one build.

Images are for amd64. Renovate opens a pull request for each new version of either, and merges it once the image it gives passes its test. The merge publishes the image.

## Limits

Only the Linux profile is supported: the fonts of the macOS and Windows ones are left out, along with a few of Adobe and Microsoft, because they are not free to share.

## Development

```bash
docker build -t camoucat . && ./test/run.sh camoucat && ./test/window.sh camoucat
```
