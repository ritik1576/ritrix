# Review: How DNS Resolution Works

**APPROVAL REQUIRED — script and storyboard are pending human review.**

- Category: Networking and Web Infrastructure
- Audience: Early-career software developers who understand URLs and HTTP but are new to DNS internals
- Difficulty: beginner
- Platforms: linkedin, instagram_reels, youtube_shorts
- Estimated duration: 60.7s; imported audio determines actual duration.

## Research claims

- **Your device asks a recursive resolver** — A stub resolver cannot complete all resolution itself and generally depends on a recursive resolver. Sources: [RFC 8499: DNS Terminology](https://www.rfc-editor.org/rfc/rfc8499.html)
- **Check the cache and its TTL** — A resolver can return locally cached information. A resource record's TTL specifies how long cached data may be kept before it should be discarded. Sources: [RFC 1034: Domain Names — Concepts and Facilities](https://www.rfc-editor.org/rfc/rfc1034.html), [RFC 1035: Domain Names — Implementation and Specification](https://www.rfc-editor.org/rfc/rfc1035.html)
- **Follow DNS referrals** — When a resolver lacks the answer, it selects name servers and follows delegations to servers closer to the requested name, repeating the process as needed. Sources: [RFC 1034: Domain Names — Concepts and Facilities](https://www.rfc-editor.org/rfc/rfc1034.html)
- **Get the authoritative record** — The authoritative zone data contains the resource records for names in that zone. DNS A records carry IPv4 addresses and AAAA records carry IPv6 addresses. Sources: [RFC 1034: Domain Names — Concepts and Facilities](https://www.rfc-editor.org/rfc/rfc1034.html), [RFC 1035: Domain Names — Implementation and Specification](https://www.rfc-editor.org/rfc/rfc1035.html), [RFC 3596: DNS Extensions to Support IP Version 6](https://www.rfc-editor.org/rfc/rfc3596.html)
- **Return and cache the answer** — The resolver returns an answer to the client and may cache received data while its TTL is valid; RFC 1034 specifies caching a response when the TTL is greater than zero. Sources: [RFC 1034: Domain Names — Concepts and Facilities](https://www.rfc-editor.org/rfc/rfc1034.html), [RFC 1035: Domain Names — Implementation and Specification](https://www.rfc-editor.org/rfc/rfc1035.html)

## Narration script

### 1. A name isn't an address

You type a website name. What finds its address before the page opens?

### 2. Ask a recursive resolver

Your device's stub resolver asks a recursive resolver to finish the lookup.

### 3. Check the cache first

The resolver checks its cache first. A fresh record can answer immediately; its TTL tells the resolver when to discard it.

### 4. Follow the referrals

On a cache miss, the resolver follows referrals. It asks the root first, then the right top-level domain, then the authoritative servers.

### 5. Ask the authority

The authoritative server returns the requested DNS record, such as an IPv4 A record or an IPv6 AAAA record.

### 6. Return it. Cache it.

The resolver sends the answer back and caches it only while its TTL remains valid. A later lookup can skip the upstream trip.

### 7. The key takeaway

DNS turns names into addresses through a hierarchy and caching. Then your browser can connect. Save this for your next systems design review.

## Storyboard and existing components

- **The name-to-address question** (client_to_resolver): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline, marker_highlight
  - reveal at “You type a website name” → Your device asks a recursive resolver
- **Your device asks a recursive resolver** (client_to_resolver): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline
  - send_packet at “Your device's stub resolver asks” → Recursive Resolver
  - show_component at “recursive resolver to finish” → Recursive Resolver
- **Check the cache and its TTL** (resolver_cache_check): paper_canvas, handwritten_reveal, server_iso, marker_highlight, underline
  - highlight at “A fresh record can answer immediately” → Cache hit
  - highlight at “its TTL tells the” → TTL
- **Follow DNS referrals** (hierarchical_referral_flow): paper_canvas, handwritten_reveal, server_iso, connector_packet, underline
  - send_packet at “It asks the root first” → Root Name Server
  - send_packet at “then the right top-level domain” → TLD Name Server
- **Get the authoritative record** (hierarchical_referral_flow): paper_canvas, handwritten_reveal, server_iso, connector_packet, underline, marker_highlight
  - send_packet at “returns the requested DNS record” → Recursive Resolver
  - highlight at “an IPv6 AAAA record” → AAAA
- **Return and cache the answer** (resolver_cache_check): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, marker_highlight, underline
  - send_packet at “The resolver sends the answer back” → Client
  - highlight at “while its TTL” → TTL
- **The takeaway** (hierarchical_referral_flow): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline, marker_highlight
  - highlight at “DNS turns names into addresses” → Key takeaway

## LinkedIn text post

You type a website name. What finds its address before the page opens?

Here's the flow:
• Your device's stub resolver asks a recursive resolver to finish the lookup.
• A fresh cached record can answer immediately; its TTL tells the resolver when to discard it.
• On a cache miss, the resolver follows referrals from the DNS root toward the domain's delegated servers.
• The authoritative server returns the requested record, such as an IPv4 A record or an IPv6 AAAA record.
• The resolver returns the answer and keeps it cached while the TTL remains valid, so a later lookup can skip upstream servers.

DNS turns names into addresses through a hierarchy and caching. Then your browser can connect.

Save this for your next systems design review.

#DNS #Resolution #Networking #Web

## LinkedIn carousel

1. **How DNS Resolution Works** — You type a website name. What finds its address before the page opens?
2. **Ask a recursive resolver** — Your device's stub resolver asks a recursive resolver to finish the lookup.
3. **Check the cache first** — A fresh cached record can answer immediately; its TTL tells the resolver when to discard it.
4. **Follow the referrals** — On a cache miss, the resolver follows referrals from the DNS root toward the domain's delegated servers.
5. **Ask the authority** — The authoritative server returns the requested record, such as an IPv4 A record or an IPv6 AAAA record.
6. **Return it. Cache it.** — The resolver returns the answer and keeps it cached while the TTL remains valid, so a later lookup can skip upstream servers.
7. **The takeaway** — DNS turns names into addresses through a hierarchy and caching. Then your browser can connect.

## Instagram Reels

{
  "seriesId": "networking-explained",
  "episodeId": "dns-resolution-01",
  "sequenceMode": "structured_series",
  "episodeTitle": "How DNS Resolution Works",
  "caption": "You type a website name. What finds its address before the page opens? DNS turns names into addresses through a hierarchy and caching. Then your browser can connect.",
  "description": "A step-by-step explanation of How DNS Resolution Works.",
  "hashtags": [
    "#DNS",
    "#Resolution",
    "#Networking",
    "#Web",
    "#SoftwareEngineering",
    "#Engineering",
    "#Technology"
  ]
}

## Youtube Shorts

{
  "title": "How DNS Resolution Works | explained",
  "description": "You type a website name. What finds its address before the page opens?\n\nDNS turns names into addresses through a hierarchy and caching. Then your browser can connect.\n\n#DNS #Resolution #Networking",
  "hashtags": [
    "#DNS",
    "#Resolution",
    "#Networking"
  ]
}

## Approval

Review script and storyboard, then record approval with:

    python3 engine/content_pipeline/manage_content.py approve --package export/content/dns-resolution --approver "Your Name" --approve-script --approve-storyboard
