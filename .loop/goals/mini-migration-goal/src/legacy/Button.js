// Mini-migration "before" — legacy plain JS component.
// Returns a plain vDOM-shaped object: { type, props, children }.
// This is intentionally framework-free so the verify harness can run
// with `node` alone — no `npm install`, no JSX, no React.

function createElement(type, props, ...children) {
  return { type, props: props || null, children };
}

function Button(props) {
  return createElement(
    'button',
    { onClick: props.onClick, disabled: props.disabled },
    props.label
  );
}

Button.defaultProps = { disabled: false };

module.exports = { Button, createElement };
