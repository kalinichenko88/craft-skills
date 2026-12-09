import { formatPrice } from '../../lib/money';
import type { Order } from './models/order';

export type { Order, OrderStatus } from './models/order';
export * from './queries';
export * from './requests';

export function orderLabel(order: Order): string {
  return `#${order.id}: ${formatPrice(order.totalCents)}, ${order.status}`;
}
