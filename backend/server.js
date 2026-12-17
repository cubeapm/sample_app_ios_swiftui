// Backend for the sample app: a small shop API plus endpoints that produce
// specific HTTP outcomes (status codes, slow responses) for the app's
// network scenarios.
const express = require("express");
const winston = require("winston");

const PORT = Number(process.env.PORT || 8000);

const logger = winston.createLogger({
  level: "info",
  format: winston.format.combine(winston.format.timestamp(), winston.format.json()),
  transports: [new winston.transports.Console()],
});

const products = [
  { id: 1, name: "Espresso Beans", price: 14.5, description: "Dark roast, 500 g.", stock: 40 },
  { id: 2, name: "Pour-over Kettle", price: 39.0, description: "Gooseneck, 1 litre.", stock: 12 },
  { id: 3, name: "Ceramic Dripper", price: 22.0, description: "Fits 2-4 cups.", stock: 25 },
  { id: 4, name: "Limited Edition Mug", price: 18.0, description: "Sold out, so checking out with it fails.", stock: 0 },
  { id: 5, name: "Paper Filters", price: 6.0, description: "Pack of 100.", stock: 200 },
];

const app = express();
app.use(express.json());

app.get("/health", (req, res) => {
  res.json({ status: "ok" });
});

app.get("/products", (req, res) => {
  res.json(products);
});

app.get("/products/:id", (req, res) => {
  const product = products.find((p) => p.id === Number(req.params.id));
  if (!product) {
    logger.warn("product not found", { productId: req.params.id });
    return res.status(404).json({ error: "product not found" });
  }
  res.json(product);
});

// Checkout validates stock, then calls the payments endpoint over HTTP so a
// single checkout shows a backend-to-backend call in the same trace.
app.post("/checkout", async (req, res) => {
  const items = Array.isArray(req.body?.items) ? req.body.items : [];
  if (items.length === 0) {
    return res.status(400).json({ error: "cart is empty" });
  }
  for (const item of items) {
    const product = products.find((p) => p.id === item.productId);
    if (!product) {
      return res.status(400).json({ error: `unknown product ${item.productId}` });
    }
    if (product.stock < item.quantity) {
      logger.warn("checkout rejected: out of stock", { productId: product.id });
      return res.status(409).json({ error: `${product.name} is out of stock` });
    }
  }
  const amount = items.reduce(
    (sum, item) => sum + products.find((p) => p.id === item.productId).price * item.quantity,
    0,
  );

  const payment = await fetch(`http://localhost:${PORT}/payments/authorize`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ amount }),
  });
  if (!payment.ok) {
    logger.error("payment failed", { status: payment.status });
    return res.status(502).json({ error: "payment failed" });
  }
  const orderId = `ord_${Date.now()}`;
  logger.info("order placed", { orderId, amount });
  res.json({ orderId, amount });
});

app.post("/payments/authorize", async (req, res) => {
  await sleep(150 + Math.random() * 250);
  res.json({ authorized: true, amount: req.body?.amount });
});

// GET /status/503 responds with that status code.
app.get("/status/:code", (req, res) => {
  const code = Number(req.params.code);
  if (!Number.isInteger(code) || code < 200 || code > 599) {
    return res.status(400).json({ error: "code must be 200-599" });
  }
  if (code >= 500) {
    logger.error("returning server error on request", { code });
  }
  res.status(code).json({ status: code });
});

// GET /delay/3000 responds after 3 seconds (at most 30).
app.get("/delay/:ms", async (req, res) => {
  const ms = Math.min(Number(req.params.ms) || 0, 30000);
  await sleep(ms);
  res.json({ delayedMs: ms });
});

app.use((err, req, res, next) => {
  logger.error("unhandled error", { message: err.message });
  res.status(500).json({ error: "internal error" });
});

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

app.listen(PORT, () => {
  logger.info(`backend listening on port ${PORT}`);
});
