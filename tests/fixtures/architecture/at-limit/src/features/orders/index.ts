import { request } from '../../api/client';
import { formatPrice } from '../../lib/money';

export type OrderStatus = 'placed' | 'paid' | 'shipped' | 'delivered';
export type Order = { id: string; totalCents: number; status: OrderStatus; placedAt: string };

export function listOrders(): Promise<Order[]> {
  return request<Order[]>('/orders');
}

export function getOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}`);
}

export function placeOrder(cartId: string): Promise<Order> {
  return request<Order>('/orders', { method: 'POST', body: JSON.stringify({ cartId }) });
}

export function orderLabel(order: Order): string {
  return `#${order.id}: ${formatPrice(order.totalCents)}, ${STATUS_NAMES[order.status]}`;
}

export function newestFirst(orders: Order[]): Order[] {
  return [...orders].sort((a, b) => b.placedAt.localeCompare(a.placedAt));
}

export function openOrders(orders: Order[]): Order[] {
  return orders.filter((o) => o.status !== 'delivered');
}

export function isShipped(order: Order): boolean {
  return order.status === 'shipped' || order.status === 'delivered';
}

const STATUS_NAMES: Record<OrderStatus, string> = {
  placed: 'Placed',
  paid: 'Paid',
  shipped: 'Shipped',
  delivered: 'Delivered',
};
