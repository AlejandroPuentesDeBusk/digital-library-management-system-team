import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import BookService from '#services/book_service'
import { createBookValidator, importBookValidator, updateBookValidator } from '#validators/book'

@inject()
export default class BooksController {
  constructor(protected books: BookService) {}

  /** GET /api/books */
  async index() {
    return this.books.list()
  }

  /** GET /api/books/:id */
  async show({ params }: HttpContext) {
    return this.books.find(Number(params.id))
  }

  /** POST /api/books — administrators only. */
  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createBookValidator)
    return response.created(await this.books.create(data))
  }

  /** PATCH /api/books/:id — administrators only. */
  async update({ params, request }: HttpContext) {
    const changes = await request.validateUsing(updateBookValidator)
    return this.books.update(Number(params.id), changes)
  }

  /** DELETE /api/books/:id — administrators only. */
  async destroy({ params, response }: HttpContext) {
    await this.books.delete(Number(params.id))
    return response.noContent()
  }

  /** POST /api/books/import — administrators only. */
  async import({ request, response }: HttpContext) {
    const { key, copies } = await request.validateUsing(importBookValidator)
    return response.created(await this.books.importFromOpenLibrary(key, copies))
  }
}
