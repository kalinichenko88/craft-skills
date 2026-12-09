import { request } from '../../api/client';
import type { Order } from './models/order';

export function listOrders(): Promise<Order[]> {
  return request<Order[]>('/orders');
}

export function getOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}`);
}

export function placeOrder(cartId: string): Promise<Order> {
  return request<Order>('/orders', { method: 'POST', body: JSON.stringify({ cartId }) });
}

export function cancelOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}/cancel`, { method: 'POST' });
}
