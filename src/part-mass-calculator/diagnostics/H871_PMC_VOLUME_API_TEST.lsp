;;; H871 Part Mass Calculator - Volume API diagnostic.
;;; Target: Creo Elements/Direct Modeling 18.1.
;;; The GET_VOL_PROP call below is copied from the user's working
;;; ADESIGN Export Volume LISP. This diagnostic checks selected Parts only.
;;; It does not modify geometry or model properties.
(in-package :cl-user)
(use-package :oli)

(defun h871-pmc-test-selected-parts (parts)
  (if (null parts)
      (sd-display-error "Select at least one Part.")
      (let ((ok 0) (failed 0))
        (dolist (part parts)
          (let ((volume
                 (sd-call-cmds
                   (get_vol_prop :for_part :part part :volume)
                   :failure nil)))
            (format t "~%H871 PMC VOLUME TEST")
            (format t "~%Part: ~A" (sd-inq-obj-basename part))
            (format t "~%Raw Volume: ~S" volume)
            (format t "~%Return type: ~S"
                    (if (null volume) nil (type-of volume)))
            (if (and (numberp volume) (> volume 0))
                (incf ok)
                (incf failed))))
        (sd-display-message
         (format nil "Volume API test complete.~%Valid numeric results: ~D~%Failed/invalid results: ~D.~%See Lisp output for each Part value and type."
                 ok failed)))))

(sd-defdialog 'h871_pmc_volume_api_test
  :dialog-title "H871 PMC - Test Part Volume API"
  :variables
  '((parts :value-type :part :multiple-items t :modifies :nil
           :title "Parts" :prompt-text "Select one or more solid Parts to measure."))
  :start-variable 'parts
  :ok-action '(h871-pmc-test-selected-parts parts))

;;; End of H871_PMC_VOLUME_API_TEST.lsp
