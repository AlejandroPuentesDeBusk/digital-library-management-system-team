import Book from '#models/book'
import User from '#models/user'
import type { UserRole } from '#models/user'

let sequence = 0

export async function createUser(role: UserRole = 'student') {
  sequence += 1
  return User.create({
    fullName: `Test ${role} ${sequence}`,
    email: `${role}${sequence}@tests.local`,
    password: 'Password123!',
    role,
  })
}

export async function createBook(copies = 1) {
  sequence += 1
  return Book.create({ title: `Test book ${sequence}`, author: 'Test author', copies })
}
