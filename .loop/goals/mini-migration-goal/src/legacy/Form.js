// Mini-migration "before" — legacy plain JS component.
// Uses createElement from Button.js so the verify harness can run with
// plain `node`, no React, no JSX.

const { createElement } = require('./Button.js');

function Form(props, state) {
  // For testing purposes we accept initialValue via props.
  // Real React Form would call useState; here we just read props for output.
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
