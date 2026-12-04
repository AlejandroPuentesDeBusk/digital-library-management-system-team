import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import { createUser } from '#tests/helpers'

test.group('Authentication', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('a new account is always created as a student', async ({ client }) => {
    const response = await client.post('/api/auth/register').json({
      fullName: 'Ana López',
      email: 'ana@tests.local',
      password: 'Password123!',
    })

    response.assertStatus(201)
    response.assertBodyContains({ email: 'ana@tests.local', role: 'student' })
    response.assertBodyNotContains({ password: 'Password123!' })
  })

  test('invalid registration data is rejected with 422', async ({ client }) => {
    const response = await client.post('/api/auth/register').json({
      fullName: 'A',
      email: 'not-an-email',
      password: '123',
    })

    response.assertStatus(422)
  })

  test('valid credentials return a token and the profile', async ({ client, assert }) => {
    const user = await createUser()

    const response = await client.post('/api/auth/login').json({
      email: user.email,
      password: 'Password123!',
    })

    response.assertStatus(200)
    assert.isString(response.body().token)
    assert.equal(response.body().user.email, user.email)
  })

  test('a wrong password is rejected', async ({ client }) => {
    const user = await createUser()

    const response = await client.post('/api/auth/login').json({
      email: user.email,
      password: 'WrongPassword!',
    })

    response.assertStatus(400)
  })

  test('private routes need a token', async ({ client }) => {
    const response = await client.get('/api/books')
    response.assertStatus(401)
  })
})
