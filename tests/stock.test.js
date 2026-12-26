const request = require('supertest');
const app = require('../src/app');

describe('POST /stock', () => {
  test('returns remaining stock for valid input', async () => {
    const res = await request(app).post('/stock').send({ quantity: 50, sold: 20 });
    expect(res.statusCode).toBe(200);
    expect(res.body.remaining).toBe(30);
  });

  test('returns 400 when sold is more than quantity', async () => {
    const res = await request(app).post('/stock').send({ quantity: 10, sold: 15 });
    expect(res.statusCode).toBe(400);
    expect(res.body.error).toBeDefined();
  });
});
