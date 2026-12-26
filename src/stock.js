// checks that a value is a whole number and not below zero
function isValidCount(value) {
  return typeof value === 'number' && Number.isInteger(value) && value >= 0;
}

// returns { remaining } on success or { error } when input is not ok
function calculateStock(quantity, sold) {
  if (!isValidCount(quantity) || !isValidCount(sold)) {
    return { error: 'quantity and sold must be non-negative integers' };
  }
  if (sold > quantity) {
    return { error: 'sold cannot be greater than quantity' };
  }
  return { remaining: quantity - sold };
}

module.exports = { calculateStock, isValidCount };
