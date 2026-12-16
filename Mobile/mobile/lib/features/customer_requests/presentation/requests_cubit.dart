import 'package:core_shared/core_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RequestsState extends Equatable {
  const RequestsState({this.items = const [], this.loading = false, this.error, this.errorSeq = 0});
  final List<ServiceRequest> items;
  final bool loading;
  final String? error;

  /// Increments on every new failure so the message reappears even when the text repeats.
  final int errorSeq;

  @override
  List<Object?> get props => [items, loading, error, errorSeq];
}

/// Serves the customer (his requests) and the technician (his work) by role.
class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(this._repo, this._user) : super(const RequestsState());
  final RequestRepository _repo;
  final AppUser _user;

  Future<void> load() async {
    emit(RequestsState(items: state.items, loading: true, errorSeq: state.errorSeq));
    final r = _user.role == UserRole.customer ? await _repo.customerRequests(_user.id) : await _repo.technicianJobs(_user.id);
    if (isClosed) return; // المستخدم سابق الشاشة قبل ما الرد يرجع
    emit(r.when(ok: (list) => RequestsState(items: list, errorSeq: state.errorSeq), err: (f) => RequestsState(items: state.items, error: f.message, errorSeq: state.errorSeq + 1)));
  }

  /// Runs one write and reloads the list. Returns the updated request so a screen can
  /// move straight on to the next step, and null when the write failed.
  Future<ServiceRequest?> _run(Future<Result<ServiceRequest>> Function() action) async {
    final r = await action();
    if (isClosed) return null;
    ServiceRequest? updated;
    r.when(
      ok: (v) => updated = v,
      err: (f) => emit(RequestsState(items: state.items, error: f.message, errorSeq: state.errorSeq + 1)),
    );
    if (updated == null) return null;
    await load();
    return updated;
  }

  /// [contactPhone] the number the technician will call (one of the customer's numbers or a new one).
  Future<void> create(String type, String details, String address, String contactPhone) => _run(
        () => _repo.createRequest(customer: _user, serviceType: type, details: details, address: address, contactPhone: contactPhone),
      );
  Future<void> setStatus(String id, RequestStatus s) => _run(() => _repo.updateStatus(id, s));
  Future<void> declineRepair(String id) => _run(() => _repo.declineRepair(id));

  /// The technician records the amount he collected from the customer after the repair.
  Future<void> finish(String id, num collectedAmount) => _run(() => _repo.finishJob(id, collectedAmount));

  /// The customer confirms the same amount the technician collected. Any difference goes to the admin as a dispute.
  Future<ServiceRequest?> confirmAmount(String id, num amount) => _run(() => _repo.confirmCollectedAmount(id, amount));

  /// The customer rates the technician after the amount is confirmed. It does not touch the status.
  Future<void> rate(String id, int stars, String comment) => _run(() => _repo.rateRequest(id, stars, comment));
  Future<void> dispute(String id) => _run(() => _repo.disputeAmount(id));
  Future<void> cancel(String id) => _run(() => _repo.cancelRequest(id));
}

/// Surfaces the failure of any call (confirm amount, object, price...) to the user instead of failing silently.
class RequestsErrorListener extends StatelessWidget {
  const RequestsErrorListener({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<RequestsCubit, RequestsState>(
        listenWhen: (a, b) => b.error != null && a.errorSeq != b.errorSeq && b.items.isNotEmpty,
        listener: (context, state) {
          final m = ScaffoldMessenger.of(context);
          m.hideCurrentSnackBar();
          m.showSnackBar(SnackBar(
            content: Text(state.error!),
            action: SnackBarAction(label: 'حدّث', onPressed: () => context.read<RequestsCubit>().load()),
          ));
        },
        child: child,
      );
}
