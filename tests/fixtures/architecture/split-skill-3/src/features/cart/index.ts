import { request } from '../../api/client';
import { formatPrice } from '../../lib/money';
import type { Discount } from './models/discount';

export { checkDiscount } from './check-discount';
export type { Discount } from './models/discount';

export type CartItem = { productId: string; name: string; unitPriceCents: number; quantity: number };
export type Cart = { items: CartItem[]; discount?: Discount };

export function emptyCart(): Cart {
  return { items: [] };
}

export function addItem(cart: Cart, item: CartItem): Cart {
  const existing = cart.items.find((i) => i.productId === item.productId);
  if (!existing) return { ...cart, items: [...cart.items, item] };
  return {
    ...cart,
    items: cart.items.map((i) =>
      i.productId === item.productId ? { ...i, quantity: i.quantity + item.quantity } : i,
    ),
  };
}

export function removeItem(cart: Cart, productId: string): Cart {
  return { ...cart, items: cart.items.filter((i) => i.productId !== productId) };
}

export function applyDiscount(cart: Cart, discount: Discount): Cart {
  return { ...cart, discount };
}

export function lineTotalCents(item: CartItem): number {
  return item.unitPriceCents * item.quantity;
}

export function subtotalCents(cart: Cart): number {
  return cart.items.reduce((sum, item) => sum + lineTotalCents(item), 0);
}

// ponytail: float math, a percent as 9.2 can lose a half cent; use integer math if the client ever charges
export function discountCents(cart: Cart): number {
  return Math.round((subtotalCents(cart) * (cart.discount?.percent ?? 0)) / 100);
}

export function totalCents(cart: Cart): number {
  return subtotalCents(cart) - discountCents(cart);
}

export function cartSummary(cart: Cart): string {
  const lines = cart.items.map((i) => `${i.name} x${i.quantity}: ${formatPrice(lineTotalCents(i))}`);
  if (cart.discount) {
    const { code, percent } = cart.discount;
    lines.push(`Discount ${code} (${percent}%): ${formatPrice(totalCents(cart) - subtotalCents(cart))}`);
  }
  return [...lines, `Total: ${formatPrice(totalCents(cart))}`].join('\n');
}

export function loadCart(): Promise<Cart> {
  return request<Cart>('/cart');
}

export function saveCart(cart: Cart): Promise<Cart> {
  return request<Cart>('/cart', { method: 'PUT', body: JSON.stringify(cart) });
}
