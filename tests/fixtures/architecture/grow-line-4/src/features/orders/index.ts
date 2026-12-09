import { formatPrice } from '../../lib/money';

export * from './requests';

export type OrderStatus = 'placed' | 'paid' | 'shipped' | 'delivered' | 'returned' | 'cancelled';
export type Order = { id: string; totalCents: number; status: OrderStatus };

export function orderLabel(order: Order): string {
  return `#${order.id}: ${formatPrice(order.totalCents)}, ${order.status}`;
}
