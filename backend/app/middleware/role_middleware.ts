import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'
import type { UserRole } from '#models/user'

/**
 * Server-side role check (RBAC). Must run after the auth middleware.
 * The role is read from MySQL on every request, so the Flutter client
 * hiding a button is never the only protection.
 */
export default class RoleMiddleware {
  async handle(ctx: HttpContext, next: NextFn, options: { roles: UserRole[] }) {
    const user = ctx.auth.getUserOrFail()

    if (!options.roles.includes(user.role)) {
      return ctx.response.forbidden({
        message: `This action requires the ${options.roles.join(' or ')} role`,
      })
    }

    return next()
  }
}
