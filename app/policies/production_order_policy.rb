class ProductionOrderPolicy < ApplicationPolicy
    # Scope: filtra qué órdenes puede ver el usuario
    class Scope < ApplicationPolicy::Scope
      def resolve
        if user.admin?
          # Admin ve todas las órdenes
          scope.all
        else
          # Responsable y Operario solo ven sus órdenes asignadas
          scope.where(responsible_id: user.id)
        end
      end
    end

    # index? - ¿Puede ver la lista?
    def index?
      true  # Todos los usuarios autenticados pueden ver la lista (filtrada por scope)
    end

    # show? - ¿Puede ver esta orden específica?
    def show?
      admin_or_assigned?
    end

    # create? - ¿Puede crear órdenes?
    def create?
      user.admin? || user.responsable?
    end

    # update? - ¿Puede actualizar esta orden?
    def update?
      admin_or_assigned_responsable?
    end

    # destroy? - ¿Puede eliminar esta orden?
    def destroy?
      admin_or_assigned_responsable?
    end

    # Métodos para estadísticas (custom endpoints)
    def statistics?
      user.admin? || user.responsable?
    end

    def urgent_with_details?
      user.admin? || user.responsable?
    end

    def urgent_with_expired_tasks?
      user.admin? || user.responsable?
    end

    private

    # Admin O está asignado a esta orden
    def admin_or_assigned?
      user.admin? || record.responsible_id == user.id
    end

    # Admin O (Responsable Y está asignado a esta orden)
    def admin_or_assigned_responsable?
      user.admin? || (user.responsable? && record.responsible_id == user.id)
    end
  end