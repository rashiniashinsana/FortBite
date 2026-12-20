const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const MENU_CATEGORIES = ['coffee', 'food', 'pastry', 'beverage'];
const ORDER_STATUSES = ['pending', 'preparing', 'ready', 'completed', 'cancelled'];
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const MAX_POSTGRES_INTEGER = 2147483647;

class ValidationError extends Error {
  constructor(message) {
    super(message);
    this.statusCode = 400;
  }
}

function requireText(value, field, { min = 1, max = 255 } = {}) {
  const text = typeof value === 'string' ? value.trim() : '';
  if (text.length < min || text.length > max) {
    throw new ValidationError(`${field} must be between ${min} and ${max} characters.`);
  }
  return text;
}

function optionalText(value, field, max) {
  if (value === undefined || value === null || value === '') return null;
  return requireText(value, field, { min: 1, max });
}

function requirePositiveInt(value, field) {
  const number = Number(value);
  if (!Number.isInteger(number) || number <= 0 || number > MAX_POSTGRES_INTEGER) {
    throw new ValidationError(`${field} must be a positive integer.`);
  }
  return number;
}

function requirePrice(value, field = 'price_lkr') {
  const price = Number(value);
  if (!Number.isFinite(price) || price <= 0 || price > 100000) {
    throw new ValidationError(`${field} must be between 1 and 100000 LKR.`);
  }
  return Math.round(price * 100) / 100;
}

function requireEmail(value) {
  const email = typeof value === 'string' ? value.trim().toLowerCase() : '';
  if (!EMAIL_PATTERN.test(email) || email.length > 160) {
    throw new ValidationError('A valid email address is required.');
  }
  return email;
}

function requireUuid(value, field = 'order_uuid') {
  if (typeof value !== 'string' || !UUID_PATTERN.test(value)) {
    throw new ValidationError(`${field} must be a valid UUID.`);
  }
  return value.toLowerCase();
}

function requireOrderItems(items) {
  if (!Array.isArray(items) || items.length === 0 || items.length > 30) {
    throw new ValidationError('An order needs between 1 and 30 items.');
  }
  return items.map((item) => {
    const quantity = Number(item.quantity);
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 50) {
      throw new ValidationError('Item quantity must be between 1 and 50.');
    }
    return {
      menu_item_id: requirePositiveInt(item.menu_item_id ?? item.menuItemId, 'menu_item_id'),
      name: requireText(item.name, 'Item name', { max: 100 }),
      unit_price_lkr: requirePrice(item.unit_price_lkr ?? item.unitPriceLkr, 'unit_price_lkr'),
      quantity,
      note: optionalText(item.note, 'Item note', 140),
    };
  });
}

function orderTotal(items) {
  return Math.round(items.reduce((sum, i) => sum + i.unit_price_lkr * i.quantity, 0) * 100) / 100;
}

/**
 * Parses the phone's order time. App versions before the Supabase migration sent
 * local time without an offset, so read those as Sri Lanka time, not server time.
 */
function toTimestamp(value) {
  if (!value) return new Date();
  const hasOffset = typeof value !== 'string' || /(Z|[+-]\d{2}:?\d{2})$/i.test(value.trim());
  const date = new Date(hasOffset ? value : `${value.trim()}+05:30`);
  return Number.isNaN(date.getTime()) ? new Date() : date;
}

module.exports = {
  MENU_CATEGORIES,
  ORDER_STATUSES,
  ValidationError,
  requireText,
  optionalText,
  requirePositiveInt,
  requirePrice,
  requireEmail,
  requireUuid,
  requireOrderItems,
  orderTotal,
  toTimestamp,
};
