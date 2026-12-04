import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import Book from '#models/book'
import Loan from '#models/loan'
import OpenLibraryService from '#services/open_library_service'
import { createBook, createUser } from '#tests/helpers'

const originalFetch = globalThis.fetch

test.group('Books and Open Library', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())
  group.each.setup(() => {
    OpenLibraryService.reset()
    return () => {
      globalThis.fetch = originalFetch
    }
  })

  test('a student cannot create books (403)', async ({ client }) => {
    const student = await createUser('student')

    const response = await client
      .post('/api/books')
      .json({ title: 'Hack', author: 'Nobody', copies: 1 })
      .loginAs(student)

    response.assertStatus(403)
  })

  test('an administrator can create a book', async ({ client }) => {
    const admin = await createUser('admin')

    const response = await client
      .post('/api/books')
      .json({ title: 'Refactoring', author: 'Martin Fowler', copies: 2 })
      .loginAs(admin)

    response.assertStatus(201)
    response.assertBodyContains({ title: 'Refactoring', availableCopies: 2 })
  })

  test('external search returns normalized metadata', async ({ client, assert }) => {
    const student = await createUser('student')
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({
          docs: [
            {
              key: '/works/OL27482W',
              title: 'The Hobbit',
              author_name: ['J.R.R. Tolkien'],
              cover_i: 42,
            },
            { key: '/books/OL1M', title: 'Edition, not a work' },
          ],
        }),
        { status: 200 }
      )

    const response = await client
      .get('/api/external-books/search')
      .qs({ q: 'the hobbit' })
      .loginAs(student)

    response.assertStatus(200)
    assert.deepEqual(response.body(), [
      {
        key: '/works/OL27482W',
        title: 'The Hobbit',
        author: 'J.R.R. Tolkien',
        coverUrl: 'https://covers.openlibrary.org/b/id/42-M.jpg',
        bookId: null,
        availableCopies: null,
        suggestedByMe: false,
      },
    ])
  })

  test('an Open Library failure becomes a controlled 503', async ({ client }) => {
    const student = await createUser('student')
    globalThis.fetch = async () => {
      throw new Error('network down')
    }

    const response = await client
      .get('/api/external-books/search')
      .qs({ q: 'tolkien' })
      .loginAs(student)

    response.assertStatus(503)
    response.assertBody({ message: 'Book provider unavailable' })
  })

  test('copies cannot drop below the books currently lent', async ({ client }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')
    const book = await createBook(2)
    await book.related('loans').create({ userId: student.id, status: 'approved' })

    const response = await client.patch(`/api/books/${book.id}`).json({ copies: 0 }).loginAs(admin)

    response.assertStatus(409)
  })
})

test.group('Deleting books', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('an administrator can delete a book without loans', async ({ client, assert }) => {
    const admin = await createUser('admin')
    const book = await createBook(1)

    const response = await client.delete(`/api/books/${book.id}`).loginAs(admin)

    response.assertStatus(204)
    assert.isNull(await Book.find(book.id))
  })

  test('a book with a pending or active loan cannot be deleted (409)', async ({
    client,
    assert,
  }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')
    const book = await createBook(1)
    await book.related('loans').create({ userId: student.id, status: 'pending' })

    const response = await client.delete(`/api/books/${book.id}`).loginAs(admin)

    response.assertStatus(409)
    response.assertBody({ message: 'Cannot delete a book with pending or active loans' })
    assert.isNotNull(await Book.find(book.id))
  })

  test('finished loans are removed together with the book', async ({ client, assert }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')
    const book = await createBook(1)
    await book.related('loans').create({ userId: student.id, status: 'returned' })
    await book.related('loans').create({ userId: student.id, status: 'rejected' })

    const response = await client.delete(`/api/books/${book.id}`).loginAs(admin)

    response.assertStatus(204)
    assert.lengthOf(await Loan.query().where('book_id', book.id), 0)
  })

  test('a student cannot delete books (403)', async ({ client }) => {
    const student = await createUser('student')
    const book = await createBook(1)

    const response = await client.delete(`/api/books/${book.id}`).loginAs(student)

    response.assertStatus(403)
  })

  test('deleting a missing book returns 404', async ({ client }) => {
    const admin = await createUser('admin')

    const response = await client.delete('/api/books/999999').loginAs(admin)

    response.assertStatus(404)
  })
})
