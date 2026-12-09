import { request } from '../../api/client';
import type { Order } from './models/order';

export function listOrders(): Promise<Order[]> {
  return request<Order[]>('/orders');
}

export function getOrder(id: string): Promise<Order> {
  return request<Order>(`/orders/${id}`);
}

export function getInvoiceUrl(id: string): Promise<{ url: string }> {
  return request<{ url: string }>(`/orders/${id}/invoice`);
}

export function searchOrders(query: string): Promise<Order[]> {
  const q = encodeURIComponent(query);

  return request<Order[]>(`/orders?q=${q}`);
}
