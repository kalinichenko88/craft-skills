import { request } from '../../api/client';
import type { Order } from './models/order';

export function placeOrder(cartId: string): Promise<Order> {
  return request<Order>('/orders', { method: 'POST', body: JSON.stringify({ cartId }) });
}

export function payOrder(id: string, paymentToken: string): Promise<Order> {
  const body = JSON.stringify({ paymentToken });

  return request<Order>(`/orders/${id}/pay`, { method: 'POST', body });
}

export function returnOrder(id: string, reason: string): Promise<Order> {
  return request<Order>(`/orders/${id}/return`, { method: 'POST', body: JSON.stringify({ reason }) });
}

export function reorder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}/reorder`, { method: 'POST' });
}

export function deleteDraft(id: string): Promise<void> {
  return request<void>(`/orders/${id}/draft`, { method: 'DELETE' });
}

export function cancelOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}/cancel`, { method: 'POST' });
}
