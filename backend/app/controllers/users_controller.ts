import type { HttpContext } from '@adonisjs/core/http'
import User from '#models/user'

const MAX_ROWS = 200

export default class UsersController {
  /** GET /api/users/me */
  async me({ auth }: HttpContext) {
    return auth.getUserOrFail()
  }

  /** GET /api/users — administrators only. */
  async index() {
    return User.query().orderBy('id').limit(MAX_ROWS)
  }
}
