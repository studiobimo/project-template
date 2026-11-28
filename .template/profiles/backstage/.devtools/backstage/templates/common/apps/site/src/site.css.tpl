:root {
  color-scheme: light dark;
  font-family: system-ui, sans-serif;
  line-height: 1.5;
}

body {
  margin: 0;
}

header,
footer,
main > section {
  box-sizing: border-box;
  margin: 0 auto;
  max-width: 64rem;
  padding: 1.5rem;
}

nav ul,
footer ul {
  display: flex;
  gap: 1rem;
  list-style: none;
  margin: 0;
  padding: 0;
}

section[data-block='cards'] > ul {
  display: grid;
  gap: 1rem;
  grid-template-columns: repeat(auto-fit, minmax(14rem, 1fr));
  list-style: none;
  padding: 0;
}
