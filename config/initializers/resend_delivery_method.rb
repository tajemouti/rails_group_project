require_relative '../../app/mailers/resend_delivery_method'

ActionMailer::Base.add_delivery_method :resend, ResendDeliveryMethod
