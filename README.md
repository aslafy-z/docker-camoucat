# docker-camoucat

[camofox-browser](https://github.com/jo-inc/camofox-browser), a browser driven over HTTP, with two changes from its own image:

- **The latest browser.** [Camoucat](https://github.com/daijro/camoucat), the new name of Camoufox, betas included.
- **Paste works in its screen.** The VNC server of the original does not hand the clipboard over to the browser.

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
| `159.0-beta.52-camofox-1.19.0` | One version of Camoucat and one of camofox-browser |

Images are for amd64. Every day, a workflow looks for new versions of both, tests an image with them, publishes it and commits the versions to the `Dockerfile`.

## Limits

Only the Linux profile is supported: the fonts of the macOS and Windows ones are left out, along with a few of Adobe and Microsoft, because they are not free to share.

## Development

```bash
docker build -t camoucat . && ./test/run.sh camoucat
```

`./update.sh` writes the latest versions in the `Dockerfile`.
