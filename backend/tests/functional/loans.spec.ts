import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import { createBook, createUser } from '#tests/helpers'

test.group('Loans', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('the same student cannot request the same book twice (409)', async ({ client }) => {
    const student = await createUser('student')
    const book = await createBook(3)

    const first = await client.post('/api/loans').json({ bookId: book.id }).loginAs(student)
    const second = await client.post('/api/loans').json({ bookId: book.id }).loginAs(student)

    first.assertStatus(201)
    second.assertStatus(409)
    second.assertBody({ message: 'Active request already exists' })
  })

  test('approving more loans than copies returns 409', async ({ client }) => {
    const admin = await createUser('admin')
    const book = await createBook(1)
    const firstStudent = await createUser()
    const secondStudent = await createUser()
    const firstLoan = await book
      .related('loans')
      .create({ userId: firstStudent.id, status: 'pending' })
    const secondLoan = await book
      .related('loans')
      .create({ userId: secondStudent.id, status: 'pending' })

    const first = await client.patch(`/api/loans/${firstLoan.id}/approve`).loginAs(admin)
    const second = await client.patch(`/api/loans/${secondLoan.id}/approve`).loginAs(admin)

    first.assertStatus(200)
    second.assertStatus(409)
    second.assertBody({ message: 'No copies available' })
  })

  test('returning an approved loan frees the copy', async ({ client }) => {
    const admin = await createUser('admin')
    const book = await createBook(1)
    const borrower = await createUser()
    const nextInLine = await createUser()
    const lent = await book.related('loans').create({ userId: borrower.id, status: 'approved' })
    const waiting = await book.related('loans').create({ userId: nextInLine.id, status: 'pending' })

    const returned = await client.post(`/api/loans/${lent.id}/return`).loginAs(admin)
    const approved = await client.patch(`/api/loans/${waiting.id}/approve`).loginAs(admin)

    returned.assertStatus(200)
    returned.assertBodyContains({ status: 'returned' })
    approved.assertStatus(200)
  })

  test('a student cannot list every loan (403)', async ({ client }) => {
    const student = await createUser('student')

    const response = await client.get('/api/loans').loginAs(student)

    response.assertStatus(403)
  })

  test('a student only sees their own history', async ({ client, assert }) => {
    const owner = await createUser('student')
    const other = await createUser('student')
    const book = await createBook(5)
    await book.related('loans').create({ userId: owner.id, status: 'pending' })
    await book.related('loans').create({ userId: other.id, status: 'pending' })

    const response = await client.get('/api/loans/me').loginAs(owner)

    response.assertStatus(200)
    assert.lengthOf(response.body(), 1)
    assert.equal(response.body()[0].userId, owner.id)
  })

  test('an administrator cannot request loans (403)', async ({ client }) => {
    const admin = await createUser('admin')
    const book = await createBook(1)

    const response = await client.post('/api/loans').json({ bookId: book.id }).loginAs(admin)

    response.assertStatus(403)
  })
})
