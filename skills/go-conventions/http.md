# An HTTP server

Read this before you write or change a file that imports `net/http`. The
steps are for a server, its middleware and its handlers; a client of an
outside API needs none of them.

1. A request has three limits: a cap on the size of its body, a rate for
   each client address, and a cap on the requests that run at once. They
   come from `rest.SizeLimit`, `tollbooth.HTTPMiddleware` of
   `github.com/didip/tollbooth/v8` and `rest.Throttle`, and answer with
   413, 429 and 503. The limiter of tollbooth gets
   `limiter.ExpirableOptions` with a `DefaultExpirationTTL`, as an hour,
   and `SetIgnoreURL(true)`: by default it keeps the count of an address
   for ten years, and counts each path of an address apart. With no limit,
   one client fills the memory or the workers of the server.
2. Each reply carries the headers `X-Content-Type-Options: nosniff` and
   `Content-Security-Policy`, as `rest.Secure` with
   `rest.SecContentSecurityPolicy` sets them. A JSON API takes the policy
   `default-src 'none'; frame-ancestors 'none'; sandbox`, and a reply with
   content of a user takes `sandbox`. A browser then runs no script that a
   reply brings.
3. A request that changes state goes through
   `http.NewCrossOriginProtection().Handler`, so that a page of another
   site cannot send it with the cookies of the user.
4. The real IP of the client comes from the forwarded headers only for a
   request from a proxy that a setting lists, with no proxy by default, as
   `rest.RealIPWithTrustedProxies` does. Else a client sets the header
   itself, and passes the rate limit with a new address on each request.
5. The global middleware goes on the router in this order: the recover,
   the security headers, the real IP, the rate limit, the cap on the
   requests at once, the cap on the body size, the app info, the ping, and
   the cross-origin protection. A panic then still gets a reply, each reply
   carries the security headers, the rate limit counts the real client, and
   a request that a limit refuses costs nothing past it.
6. A handler is a method `handleX(w, r)` of its server, and its doc comment
   names its route, as `// handleAdd serves POST /bookmarks: ...`, so that
   a search for a route finds its handler.
