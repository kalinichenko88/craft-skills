export type Order = { id: string; totalCents: number; status: OrderStatus };

export type OrderStatus = 'placed' | 'paid' | 'shipped' | 'delivered' | 'returned' | 'cancelled';
