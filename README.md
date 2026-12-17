# phron-net/api

The public [Phron](https://phron.net) API: the Protocol Buffers definitions of the
Servers and Object Storage services, and a generated Go client for them
([ConnectRPC](https://connectrpc.com)).

| Service | Purpose |
| --- | --- |
| `zonhoren.phron.v1.ServerService` | Servers: create, resize, power, firewall, SSH keys, disk backups, Custom Operating Systems, Private Networks, Server series, traffic |
| `zonhoren.phron.v1.StorageService` | Object Storage: buckets, access keys, bucket limits |

The API is served at `https://api.phron.net`. A call is an HTTPS `POST` to
`https://api.phron.net/zonhoren.phron.v1.<Service>/<Method>` with
`Authorization: Bearer <access token>`.

The Protocol Buffers package is `zonhoren.phron.v1`. The name is part of the URL
path and the wire format, so it stays as it is.

## Layout

- `proto/zonhoren/phron/v1/`: the `.proto` sources.
- `gen/zonhoren/phron/v1/`: generated Go messages (package `phronv1`).
- `gen/zonhoren/phron/v1/phronv1connect/`: generated ConnectRPC clients and server handlers.

## Using it from Go

```sh
go get github.com/phron-net/api
```

Authenticate as an API client of your Organization with the OAuth 2.0
client-credentials grant, then send the access token as a bearer token. The
token endpoint and scope for your Organization are shown on the API clients page
of the Phron console.

```go
package main

import (
	"context"
	"fmt"
	"net/http"

	"connectrpc.com/connect"

	phronv1 "github.com/phron-net/api/gen/zonhoren/phron/v1"
	"github.com/phron-net/api/gen/zonhoren/phron/v1/phronv1connect"
)

func bearer(token string) connect.Interceptor {
	return connect.UnaryInterceptorFunc(func(next connect.UnaryFunc) connect.UnaryFunc {
		return func(ctx context.Context, req connect.AnyRequest) (connect.AnyResponse, error) {
			req.Header().Set("Authorization", "Bearer "+token)
			return next(ctx, req)
		}
	})
}

func main() {
	token := "..." // from the client-credentials grant
	servers := phronv1connect.NewServerServiceClient(
		http.DefaultClient,
		"https://api.phron.net",
		connect.WithInterceptors(bearer(token)),
	)
	res, err := servers.ListServers(context.Background(),
		connect.NewRequest(&phronv1.ListServersRequest{}))
	if err != nil {
		panic(err)
	}
	for _, s := range res.Msg.Servers {
		fmt.Println(s.Id, s.Name, s.State)
	}
}
```

`phronv1connect.NewStorageServiceClient` works the same way. Access tokens are
short-lived: fetch a new one when it expires (for example with
`golang.org/x/oauth2/clientcredentials`).

## Maintaining this repository

The Go code in `gen/` is checked in so that `go get` works, and is generated from
`proto/` by [buf](https://buf.build) with locally installed, pinned plugins
(`protoc-gen-go` and `protoc-gen-connect-go`, versions in `scripts/tools.env`).
Nothing is sent to a hosted generator.

- The protos are not edited here. They are copied in by an automated push from
  the source of the API, the same files the service is built from, with only
  comments and declarations meant for its developers left out.
- `publish` (every push to `main`) lints the protos, regenerates `gen/`,
  `go.mod` and `go.sum`, vets and builds the module, commits the generated code
  when it changed, and tags the next minor version when `proto/` changed since
  the last tag.
- `ci` (pull requests) runs the same checks and fails if the generated code is
  not up to date.
- Every release carries two files, which [phron.net](https://phron.net/docs/)
  builds its API and Go reference from: `phron.openapi.yaml`, the OpenAPI 3.1
  description of the API (made from `proto/` by `scripts/openapi.sh`, with
  `protoc-gen-connect-openapi`, base in `openapi/base.yaml`), and
  `phron-api.go.json`, the reference of the Go packages in `gen/` (made by
  `scripts/reference.sh`). Both are at
  `https://github.com/phron-net/api/releases/latest/download/<file>`.

The `.proto` files are the same contract the service serves. Field names and
numbers never change incompatibly.

## License

Apache License 2.0. See [LICENSE](LICENSE).
