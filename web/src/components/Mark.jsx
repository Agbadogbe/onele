/**
 * Le logotype : un anneau surmonté d'un accent aigu, le « Ó » d'Onélé réduit à
 * deux formes. Même tracé que dans l'application mobile et que dans le favicon.
 */
export default function Mark({ size = 24 }) {
  return (
    <svg className="mark" viewBox="22 10 56 74" height={size} aria-hidden="true">
      <circle cx="50" cy="59" r="20" fill="none" stroke="currentColor" strokeWidth="9.5" />
      <path d="M48.5 29 61 17.5" stroke="currentColor" strokeWidth="9.5" strokeLinecap="round" />
    </svg>
  );
}
