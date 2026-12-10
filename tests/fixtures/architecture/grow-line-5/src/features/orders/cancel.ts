import { request } from '../../api/client';

export function cancelOrder(id: string) {
  return request(`/orders/${id}/cancel`, { method: 'POST' });
}
