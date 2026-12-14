export class TodoService {
  private todos: { id: number; title: string; createdAt: number }[] = [];
  list() { return [...this.todos].sort((a, b) => a.createdAt - b.createdAt); }
}
