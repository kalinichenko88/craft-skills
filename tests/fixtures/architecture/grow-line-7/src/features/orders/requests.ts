import { request } from '../../api/client';
import type { Order } from './index';

export function listOrders(): Promise<Order[]> {
  return request<Order[]>('/orders');
}

export function getOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}`);
}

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

export function cancelOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}/cancel`, { method: 'POST' });
}

export function reorder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}/reorder`, { method: 'POST' });
}

export function getInvoiceUrl(id: string): Promise<{ url: string }> {
  return request<{ url: string }>(`/orders/${id}/invoice`);
}

export function searchOrders(query: string): Promise<Order[]> {
  const q = encodeURIComponent(query);
  return request<Order[]>(`/orders?q=${q}`);
}

export function deleteDraft(id: string): Promise<void> {
  return request<void>(`/orders/${id}/draft`, { method: 'DELETE' });
}
