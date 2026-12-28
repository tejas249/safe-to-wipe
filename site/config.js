// Where "Join the beta" goes. Use a form link ("https://…") or an address ("mailto:…").
// While this is empty, the page says "Sign-ups open soon".
const BETA_LINK = "";

const join = document.getElementById("join");
if (join && BETA_LINK) {
  const a = document.createElement("a");
  a.className = "btn";
  a.href = BETA_LINK;
  a.textContent = "Join the free beta";
  join.replaceChildren(a);
}
