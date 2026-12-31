import { request } from '../../api/client';
import type { Discount } from './models/discount';

/** Asks the server for the percent of a code. Throws on a refused code, a failed request or a wrong percent. */
export async function checkDiscount(code: string): Promise<Discount> {
  const { percent } = await request<{ percent: unknown }>('/discounts/check', {
    method: 'POST',
    body: JSON.stringify({ code }),
  });
  if (typeof percent !== 'number' || percent <= 0 || percent > 100) {
    throw new Error(`The discount check returned a wrong percent: ${percent}`);
  }
  return { code, percent };
}
