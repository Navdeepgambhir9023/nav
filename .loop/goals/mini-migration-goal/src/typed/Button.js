// Typed Button — the "after" of the mini-migration.
// JSDoc-typed (so plain `node` can run it without a TS toolchain);
// serves as the TypeScript-style target for the migration.

const { createElement } = require('../legacy/Button.js');

/**
 * @param {import('../types/component-types').ButtonProps} props
 * @returns {import('../types/component-types').VNode}
 */
function Button(props) {
  return createElement(
    'button',
    { onClick: props.onClick, disabled: props.disabled || false },
    props.label
  );
}

module.exports = { Button };
