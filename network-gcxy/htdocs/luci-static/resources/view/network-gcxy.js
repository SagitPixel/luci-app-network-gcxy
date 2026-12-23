'use strict';
'require view';
'require form';
'require rpc';
'require poll';
'require ui';

var statusCall = rpc.declare({
	object: 'luci.network-gcxy',
	method: 'status',
	expect: { '': {} }
});

var actions = {};
[ 'force', 'test', 'reconnect', 'clear' ].forEach(function(method) {
	actions[method] = rpc.declare({
		object: 'luci.network-gcxy',
		method: method,
		expect: { '': {} }
	});
});

return view.extend({
	load: function() {
		return L.resolveDefault(statusCall(), {});
	},

	render: function(initial) {
		var map = new form.Map('network-gcxy', _('新疆工程学院宿舍网络自动认证'),
			_('后台定时检测校园网连接，断网时自动尝试重新认证。'));
		var section = map.section(form.NamedSection, 'main', 'login', _('参数设置'));
		var enabled = section.option(form.Flag, 'enabled', _('启用自动认证'));
		enabled.rmempty = false;

		var phone = section.option(form.Value, 'phone', _('认证手机号'));
		phone.description = _('系统会自动在手机号前添加 g。');
		phone.rmempty = true;
		enabled.validate = function(sectionId, value) {
			if (value === '1' && !/^[0-9]{11}$/.test(phone.formvalue(sectionId) || ''))
				return _('启用自动认证前请填写有效手机号');
			return true;
		};
		phone.validate = function(sectionId, value) {
			if (value && !/^[0-9]{11}$/.test(value))
				return _('请输入 11 位手机号');
			if (!value && enabled.formvalue(sectionId) === '1')
				return _('启用自动认证前请填写手机号');
			return true;
		};

		var serviceNode = E('strong');
		var statusNode = E('span');
		var actionNode = E('span');
		var logNode = E('textarea', {
			'class': 'cbi-input-textarea',
			'rows': 14,
			'readonly': 'readonly',
			'style': 'width:100%; resize:vertical;',
			'aria-label': _('详细运行日志')
		});

		function update(data) {
			var available = typeof data.running === 'boolean';
			serviceNode.textContent = !available ? _('状态获取失败') :
				data.running ? _('运行中') : data.enabled ? _('已启用，服务未运行') : _('已停用');
			statusNode.textContent = data.status || _('等待检测');
			actionNode.textContent = data.action || _('等待操作');
			var log = data.log || _('等待日志生成...');
			if (logNode.value !== log) {
				logNode.value = log;
				logNode.scrollTop = logNode.scrollHeight;
			}
		}

		function refresh() {
			return statusCall().then(update).catch(function() {
				serviceNode.textContent = _('无法读取服务状态');
			});
		}

		function button(method, label, cssClass) {
			var node = E('button', {
				'class': 'btn cbi-button ' + cssClass,
				'type': 'button',
				'disabled': !L.hasViewPermission() || null,
				'click': function() {
					node.disabled = true;
					return actions[method]().then(function(result) {
						ui.addNotification(null, E('p', {}, [
							result.message || _('操作返回异常')
						]), result.ok ? 'info' : 'warning');
					}).catch(function(error) {
						ui.addNotification(null, E('p', {}, [ String(error) ]), 'error');
					}).then(refresh).finally(function() {
						node.disabled = !L.hasViewPermission();
					});
				}
			}, [ label ]);
			return node;
		}

		update(initial);
		var statusPanel = E('div', { 'class': 'cbi-section' }, [
			E('h3', {}, [ _('当前状态') ]),
			E('p', {}, [ _('后台服务：'), serviceNode ]),
			E('p', {}, [ _('运行状态：'), statusNode ]),
			E('p', {}, [ _('最新动态：'), actionNode ])
		]);
		var operations = E('div', { 'class': 'cbi-section' }, [
			E('h3', {}, [ _('快捷操作') ]),
			E('p', {}, [
				button('force', _('强制执行认证'), 'cbi-button-apply'), ' ',
				button('reconnect', _('重连 WAN 接口'), 'cbi-button-reload'), ' ',
				button('test', _('立即检测网络'), 'cbi-button-action')
			]),
			E('h3', {}, [ _('详细运行日志') ]),
			logNode,
			E('p', {}, [ button('clear', _('清理日志'), 'cbi-button-remove') ])
		]);

		return map.render().then(function(content) {
			poll.add(refresh, 3);
			return E('div', {}, [ statusPanel, content, operations ]);
		});
	}
});
