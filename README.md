# Agrix server

An optional companion server for the [Agrix iOS app](https://github.com/hristovskii/agrix-ios-app), written in Swift with [Hummingbird](https://github.com/hummingbird-project/hummingbird). It keeps the Pl@ntNet API key on the server instead of inside the app and forwards plant photos to Pl@ntNet.

**The app does not need it.** The app builds and runs on its own; the server is an extra.

## Start

You need a Mac with Xcode 26 or later. No database, Docker or accounts. The first start downloads and compiles the packages, so it takes longer.

```bash
swift run
```

The server is now on `http://localhost:8080` in **demo mode**: it returns sample results, not an analysis of the photo.

For real results, get a free key at https://my.plantnet.org and start it with:

```bash
PLANTNET_API_KEY=your-key swift run
```

## Use it from the app

With the server running, open the app in the simulator: **Profile › Data**, turn **Use demo data** off, then **Use Agrix server** on. If the server is stopped, the app says so and uses its own demo data. A real iPhone cannot reach the Mac's `localhost`.

## API

The identification routes use the same paths, form fields and JSON as Pl@ntNet.

| Route | Result |
|---|---|
| `GET /health` | `{"status":"ok","mode":"demo"}` or `"live"` |
| `POST /v2/identify/all` | Plant species matches |
| `POST /v2/diseases/identify` | Crop disease matches |

```bash
curl http://localhost:8080/health
```

```bash
curl -F "images=@leaf.jpg" -F "organs=leaf" http://localhost:8080/v2/identify/all
```

| Status | Meaning |
|---|---|
| 400 | Not a multipart upload, or an empty one |
| 401, 404, 429 | From Pl@ntNet: bad key, nothing recognised, daily quota used |
| 413 | Upload larger than 10 MB |
| 502 | Pl@ntNet is unreachable or failing |

## Security

- Listens on `127.0.0.1` only, because there is no login.
- The key is read from the environment and is never logged or returned. A key sent by the caller is ignored.

## Tests

```bash
swift test
```

The tests use a fake Pl@ntNet, so they need no key or internet.
