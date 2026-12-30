# docker-camoucat

[camofox-browser](https://github.com/redf0x1/camofox-browser), browsers driven over HTTP with one profile, proxy and process per user, with five changes:

- **The latest browser.** [Camoucat](https://github.com/daijro/camoucat), the new name of Camoufox, betas included.
- **Click on coordinates.** `POST /tabs/:tabId/click` also takes `"coordinates": {"x": 10, "y": 20}`, in pixels of the page.
- **Paste works in its screen.** The VNC server of the original does not hand the clipboard over to the browser.
- **Its screen is the window.** The original shows a fixed display, which leaves black around small windows.
- **Closed browsers leave nothing behind.** In the original, each one leaves dead processes, which pile up until the container stops.

```bash
docker run -d --name camoucat --shm-size 1g -p 127.0.0.1:9377:9377 -p 127.0.0.1:6080:6080 -e CAMOFOX_API_KEY=change-me -v camoucat:/home/node/.camofox ghcr.io/aslafy-z/docker-camoucat
```

Open a page:

```bash
curl -H 'Authorization: Bearer change-me' -H 'Content-Type: application/json' http://localhost:9377/tabs -d '{"userId":"me","sessionKey":"me","url":"https://example.com"}'
```

Browsers have no screen until you ask for one, which closes the tabs of that user:

```bash
curl -H 'Authorization: Bearer change-me' -H 'Content-Type: application/json' http://localhost:9377/sessions/me/toggle-display -d '{"headless":"virtual"}'
```

It is then on <http://localhost:6080/vnc.html>, for one user at a time. To paste, open the tab on the left, put the text under the clipboard icon, then press Ctrl+V in the page. Copying from the page to your machine does not work.

> [!WARNING]
> Whoever reaches these two ports controls the browsers and their sessions, and the screen has no password. Keep them on `127.0.0.1`.

The API does not start without `CAMOFOX_API_KEY`. Where the network already keeps others out, `CAMOFOX_AUTH_MODE=disabled` does without.

The API and the other settings are those of [camofox-browser](https://github.com/redf0x1/camofox-browser#environment-variables).

## Tags

| Tag | Holds |
| --- | --- |
| `latest` | The last build |
| `159.0-beta.52` | A version of Camoucat. The commit it was built from is tagged `v159.0-beta.52` |

A tag moves when the same version is built again, after an update of camofox-browser or of this repository: pin the digest to stay on one build.

Images are for amd64. Renovate opens a pull request for each new version of either, and merges it once the image it gives passes its test. The merge publishes the image.

## Limits

Only the Linux profile is supported: the fonts of the macOS and Windows ones are left out, along with a few of Adobe and Microsoft, because they are not free to share.

What a page saves while the screen is on is lost when the browser is closed right after: leave it a dozen seconds first.

## Development

`patches/` holds what is changed in the source of camofox-browser.

```bash
docker build -t camoucat . && ./test/run.sh camoucat
```
