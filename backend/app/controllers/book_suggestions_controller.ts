import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import BookSuggestionService from '#services/book_suggestion_service'
import { suggestBookValidator } from '#validators/book_suggestion'

@inject()
export default class BookSuggestionsController {
  constructor(protected suggestions: BookSuggestionService) {}

  /** POST /api/book-suggestions — students only. */
  async store({ auth, request, response }: HttpContext) {
    const { key } = await request.validateUsing(suggestBookValidator)
    const suggestion = await this.suggestions.suggest(auth.getUserOrFail().id, key)
    return response.created(suggestion)
  }

  /** GET /api/book-suggestions — administrators only. */
  async index() {
    return this.suggestions.listPending()
  }

  /** PATCH /api/book-suggestions/:workId/dismiss — administrators only. */
  async dismiss({ params, response }: HttpContext) {
    await this.suggestions.dismiss(`/works/${params.workId}`)
    return response.noContent()
  }
}
