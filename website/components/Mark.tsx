/** The logo: a solid block with a tick wiped through it. */
export const markPath =
  "M23 0H77A23 23 0 0 1 86.59 2.1L39 49.69 27.66 38.34 16.34 49.66 39 72.31 97.9 13.41A23 23 0 0 1 100 23V77A23 23 0 0 1 77 100H23A23 23 0 0 1 0 77V23A23 23 0 0 1 23 0Z";

export function Mark({ size }: { size?: number }) {
  return <svg className="mark" width={size} height={size} viewBox="0 0 100 100" aria-hidden="true"><path fill="currentColor" d={markPath} /></svg>;
}
