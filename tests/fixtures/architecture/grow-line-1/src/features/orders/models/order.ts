export type Order = { id: string; totalCents: number; status: OrderStatus; placedAt: string };

export type OrderStatus = 'placed' | 'paid' | 'shipped' | 'delivered' | 'cancelled';
