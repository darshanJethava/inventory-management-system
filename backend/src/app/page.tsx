export default function Home() {
  return (
    <main style={{ fontFamily: "system-ui", padding: "2rem" }}>
      <h1>Inventory Management API</h1>
      <p>
        REST endpoints are available under <code>/api/v1</code>. Configure{" "}
        <code>MONGODB_URI</code> and JWT secrets via environment variables.
      </p>
    </main>
  );
}
