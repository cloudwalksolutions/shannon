# Shop runbook

## Checkout times out

The shop's ingress gives a request 60 seconds by default. Exports take longer, so the export route
sets `proxy-read-timeout` to 300. If checkout itself times out, the payment provider is slow:
check its status page before changing anything here.

## Orders are missing

Orders appear in the shop a minute after payment. A missing order older than that is in the
payment provider's failed list.
