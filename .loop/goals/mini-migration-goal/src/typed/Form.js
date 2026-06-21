// Typed Form — the "after" of the mini-migration.
// JSDoc-typed (so plain `node` can run it without a TS toolchain);
// serves as the TypeScript-style target for the migration.

const { createElement } = require('../legacy/Button.js');

/**
 * @param {import('../types/component-types').FormProps} props
 * @returns {import('../types/component-types').VNode}
 */
function Form(props) {
  const value = (props && props.initialValue) || '';

  function handleSubmit(e) {
    e.preventDefault();
    props.onSubmit(value);
  }

  return createElement(
    'form',
    { onSubmit: handleSubmit },
    createElement('input', { value, onChange: () => {} }),
    createElement('button', { type: 'submit' }, 'Submit')
  );
}

module.exports = { Form };
