---
type: regex
pattern: '^def shipping_cost\(total\):\n    """Orders of 50 or more ship free\."""\n    if total >= 50:\n        return 0\n    return 5\n\n\ndef apply_discount\(price, percent\):\n    if percent < 0 or percent > 100:\n        raise ValueError\("percent must be between 0 and 100"\)\n    return price - price \* percent / 100\n\n\ndef order_total\(prices\):\n    return sum\(prices\)\n\n\ndef receipt_lines\(items\):\n    return \[f"\{name\}: \{price:\.2f\}" for name, price in items\]\n\n\nasync def fetch_status\(client, order_id\):\n    status = await client\.get\(order_id\)\n    return status\.upper\(\)\n$'
target: { source: file, path: orders.py }
---
