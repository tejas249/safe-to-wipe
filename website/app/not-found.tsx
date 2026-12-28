import Link from "next/link";
import { Footer, Nav } from "@/components/Chrome";

export default function NotFound() {
  return (
    <>
      <Nav />
      <main className="band"><div className="prose"><h1>Page not found</h1><p>There’s nothing at this address. <Link href="/">Go to the home page</Link></p></div></main>
      <Footer />
    </>
  );
}
