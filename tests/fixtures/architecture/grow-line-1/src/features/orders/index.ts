import { formatPrice } from '../../lib/money';
import type { Order, OrderStatus } from './models/order';

export type { Order, OrderStatus } from './models/order';
export { listOrders, getOrder, placeOrder, cancelOrder } from './requests';

export function orderLabel(order: Order): string {
  return `#${order.id}: ${formatPrice(order.totalCents)}, ${STATUS_NAMES[order.status]}`;
}

export function newestFirst(orders: Order[]): Order[] {
  return [...orders].sort((a, b) => b.placedAt.localeCompare(a.placedAt));
}

export function openOrders(orders: Order[]): Order[] {
  return orders.filter((o) => o.status !== 'delivered' && o.status !== 'cancelled');
}

export function isShipped(order: Order): boolean {
  return order.status === 'shipped' || order.status === 'delivered';
}

export function canCancel(order: Order): boolean {
  return order.status === 'placed' || order.status === 'paid';
}

const STATUS_NAMES: Record<OrderStatus, string> = {
  placed: 'Placed',
  paid: 'Paid',
  shipped: 'Shipped',
  delivered: 'Delivered',
  cancelled: 'Cancelled',
};
