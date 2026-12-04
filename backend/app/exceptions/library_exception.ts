import { Exception } from '@adonisjs/core/exceptions'
import type { HttpContext } from '@adonisjs/core/http'

/**
 * Expected business errors (book not found, no copies left, provider down...).
 * They are sent to the client as `{ "message": "..." }` with their HTTP status,
 * never with a stack trace.
 */
export default class LibraryException extends Exception {
  static notFound(message: string) {
    return new LibraryException(message, { status: 404, code: 'E_NOT_FOUND' })
  }

  static conflict(message: string) {
    return new LibraryException(message, { status: 409, code: 'E_CONFLICT' })
  }

  static providerUnavailable() {
    return new LibraryException('Book provider unavailable', {
      status: 503,
      code: 'E_PROVIDER_UNAVAILABLE',
    })
  }

  async handle(error: this, ctx: HttpContext) {
    ctx.response.status(error.status).send({ message: error.message })
  }
}
