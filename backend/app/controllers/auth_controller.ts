import type { HttpContext } from '@adonisjs/core/http'
import User from '#models/user'
import LibraryException from '#exceptions/library_exception'
import { loginValidator, registerValidator } from '#validators/auth'

export default class AuthController {
  /** POST /api/auth/register — every new account is a student. */
  async register({ request, response }: HttpContext) {
    const data = await request.validateUsing(registerValidator)

    const existing = await User.findBy('email', data.email)
    if (existing) {
      throw LibraryException.conflict('Email already registered')
    }

    const user = await User.create({ ...data, role: 'student' })
    return response.created(user)
  }

  /** POST /api/auth/login — returns an opaque access token and the profile. */
  async login({ request }: HttpContext) {
    const { email, password } = await request.validateUsing(loginValidator)

    const user = await User.verifyCredentials(email, password)
    const token = await User.accessTokens.create(user)

    return { token: token.value!.release(), user }
  }

  /** POST /api/auth/logout — deletes the token used for this request. */
  async logout({ auth, response }: HttpContext) {
    const user = auth.getUserOrFail()
    await User.accessTokens.delete(user, user.currentAccessToken.identifier)

    return response.noContent()
  }
}
