// Case D source file. The verify harness exercises sum() and product().

function sum(arr) {
  return arr.reduce((a, b) => a + b, 0);
}

function product(arr) {
  return arr.reduce((a, b) => a * b, 1);
}

module.exports = { sum, product };